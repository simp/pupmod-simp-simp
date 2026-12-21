# @summary This class enables a PuppetDB server with defaults set for SIMP
# compatibility.
#
# **NOTE:** Hiera variables **must** be set appropriately under the openvoxdb
# namespace
#
# @param trusted_nets
#   This is used to allow specific hosts access to PuppetDB
#
#   * This should be restricted to only those hosts that need to talk to
#     PuppetDB, primarly Puppet Masters.
#
#   * Unfortunately, this cannot be set via exported resources since PuppetDB
#     needs to be running prior to exported resources functioning properly.
#     Once PuppetDB is up, then you can switch this to exported resources mode
#     using the **use_exported_resources** variable.
#
# All other parameters are taken directly from ``openvoxdb::server``
#
# @param listen_address
# @param listen_port
# @param open_listen_port
# @param ssl_deploy_certs
# @param ssl_set_cert_paths
# @param ssl_listen_address
# @param ssl_listen_port
# @param cipher_suites
#   Cipher suites supported by PuppetDB's HTTP interface (jetty).
#   Used to set ``openvoxdb::cipher_suites``.
#
# @param use_puppet_ssl_certs
# @param disable_ssl
# @param manage_package_repo
# @param database_password
# @param read_database_username
# @param read_database_password
# @param read_database_name
# @param read_database_ssl
#   This parameter has been deprecated, because its corresponding
#   ``openvoxdb::server`` parameter has been replaced with
#   ``openvoxdb::server::read_database_jdbc_ssl_properties``.
#   Use $read_database_jdbc_ssl_properties = '?ssl=true' instead.
#
# @param read_database_jdbc_ssl_properties
#   JDBC properties appended to the read database connection string. With a
#   local database and no ``openvoxdb::server::read_database_host``,
#   ``openvoxdb`` points the read database at the main one, which has no SSL,
#   so the default is empty. Set to ``'?ssl=true'`` for a remote read database
#   that requires SSL.
# @param manage_firewall
# @param manage_puppetserver
# @param java_max_memory
# @param java_start_memory
# @param java_tmpdir
#   The Java temporary directory for PuppetDB, written as
#   ``-Djava.io.tmpdir``. The directory is created, owned by ``puppetdb``.
#
#   * It must not be on a ``noexec`` mount such as SIMP's ``/tmp``:
#     PuppetDB loads native libraries from it.
#   * The ``puppetdb`` user must be able to reach it, so it must not be
#     under a directory that user can't search, such as
#     ``/opt/puppetlabs/puppet/cache`` on a puppetserver node.
#
# @param java_heapdump_on_oom
# @param java_prefer_ipv4
# @param java_use_code_cache_flushing
# @param automatic_dlo_cleanup
# @param dlo_max_age
#   The maximum age, in days, of dead letter office entries before they are
#   cleaned up.  Only used when ``automatic_dlo_cleanup`` is true.
#
# @param postgres_version
#   The PostgreSQL major version for the local PuppetDB database.  Only used
#   when the database is managed on this host.
#
#   When unset, a new server gets version 16.  If this host already has a
#   PostgreSQL cluster of a different major version and no cluster of version
#   16, the catalog fails: installing 16 would create an empty database next
#   to the existing one.  Set this to the existing version to keep it.
#
# @param disable_update_checking
# @param firewall
#
# @author https://github.com/simp/pupmod-simp-simp/graphs/contributors
#
class simp::puppetdb (
  Simplib::Netlist                    $trusted_nets                      = simplib::lookup('simp_options::trusted_nets', { 'default_value' => ['127.0.0.1'] }),
  Simplib::IP                         $listen_address                    = '127.0.0.1',
  Simplib::Port                       $listen_port                       = 8138,
  Boolean                             $open_listen_port                  = false,
  Boolean                             $ssl_deploy_certs                  = true,
  Boolean                             $ssl_set_cert_paths                = true,
  Simplib::IP                         $ssl_listen_address                = '0.0.0.0',
  Simplib::Port                       $ssl_listen_port                   = 8139,
  Array[Simp::Puppetdb::Ciphersuites] $cipher_suites,                    # module data
  Boolean                             $use_puppet_ssl_certs              = true,
  Boolean                             $disable_ssl                       = false,
  Boolean                             $manage_package_repo               = false,
  String                              $database_password                 = simplib::passgen('simp_puppetdb'),
  String                              $read_database_username            = 'simp_puppetdb',
  String                              $read_database_password            = simplib::passgen('simp_read_puppetdb'),
  String                              $read_database_name                = 'simp_puppetdb',
  Optional[Boolean]                   $read_database_ssl                 = undef,
  String                              $read_database_jdbc_ssl_properties = '', # lint:ignore:empty_string_assignment
  Boolean                             $manage_firewall                   = true,
  Boolean                             $manage_puppetserver               = true,
  String                              $java_max_memory                   = '40%',
  Optional[String]                    $java_start_memory                 = undef,
  Stdlib::Absolutepath                $java_tmpdir                       = '/opt/puppetlabs/server/data/puppetdb/tmp',
  Boolean                             $java_heapdump_on_oom              = false,
  Boolean                             $java_prefer_ipv4                  = true,
  Boolean                             $java_use_code_cache_flushing      = true,
  Boolean                             $automatic_dlo_cleanup             = true,
  Integer[1]                          $dlo_max_age                       = 90,
  Optional[String[1]]                 $postgres_version                  = undef,
  Boolean                             $disable_update_checking           = true,
  Boolean                             $firewall                          = simplib::lookup('simp_options::firewall', { 'default_value' => false })
) {
  simplib::module_metadata::assert($module_name, { 'blacklist' => ['Windows'] })

  if $read_database_ssl !~ Undef {
    if $read_database_ssl {
      warning('$read_database_ssl is deprecated and will be removed in the next major release. Please use $read_database_jdbc_ssl_properties = "?ssl=true" instead.')
      $_read_database_jdbc_ssl_properties = '?ssl=true'
    }
    else {
      warning('$read_database_ssl is deprecated and will be removed in the next major release. Please use $read_database_jdbc_ssl_properties = "" instead.')

      $_read_database_jdbc_ssl_properties = '' # lint:ignore:empty_string_assignment
    }
  }
  else {
    $_read_database_jdbc_ssl_properties = $read_database_jdbc_ssl_properties
  }

  $_simp_manage_firewall = ($manage_firewall and $firewall)

  # A new server gets the newest supported PostgreSQL.  Never pick a different
  # major version for a host that already has a cluster: that installs a new
  # server and an empty database.
  $_default_postgres_version = '16'

  if $postgres_version =~ Undef and lookup('openvoxdb::manage_dbserver', Boolean, 'first', true) {
    $_existing_postgres_versions = pick($facts['simp_postgresql_data_versions'], [])

    if !empty($_existing_postgres_versions) and !($_default_postgres_version in $_existing_postgres_versions) {
      fail("simp::puppetdb: PostgreSQL ${join($_existing_postgres_versions, ', ')} is already initialized on this host, and the default is ${_default_postgres_version}, which would create an empty database. Set simp::puppetdb::postgres_version to the version to keep.")
    }
  }

  $_postgres_version = pick($postgres_version, $_default_postgres_version)

  # A percentage is converted to megabytes of system memory; anything else is
  # passed to Java verbatim
  if $java_max_memory =~ /^(\d+(?:\.\d+)?)%$/ {
    $_system_memory_mb = Float($facts['memory']['system']['total_bytes']) / 1048576
    $_java_max_memory = "${round($_system_memory_mb * Float($1) / 100.0)}m"
  }
  else {
    $_java_max_memory = $java_max_memory
  }

  if !defined('openvoxdb::java_args') or empty($openvoxdb::java_args) {
    $_java_heapdump_on_oom = $java_heapdump_on_oom ? {
      true    => '-XX:+HeapDumpOnOutOfMemoryError',
      default => '-XX:-HeapDumpOnOutOfMemoryError'
    }

    $_java_use_code_cache_flushing = $java_use_code_cache_flushing ? {
      true    => '-XX:+UseCodeCacheFlushing',
      default => '-XX:-UseCodeCacheFlushing'
    }

    if empty($java_start_memory) {
      $_java_start_memory = $_java_max_memory
    }
    else {
      $_java_start_memory = $java_start_memory
    }

    $_java_args = {
      '-Xmx'                         => $_java_max_memory,
      '-Xms'                         => $_java_start_memory,
      $_java_heapdump_on_oom         => '',
      $_java_use_code_cache_flushing => '',
      '-Djava.io.tmpdir='            => $java_tmpdir,
      '-Djava.net.preferIPv4Stack='  => bool2str($java_prefer_ipv4),
    }
  }

  else {
    $_java_args = $openvoxdb::java_args
  }

  $_my_defaults = {
    'listen_address'                    => $listen_address,
    'listen_port'                       => $listen_port,
    'open_listen_port'                  => $open_listen_port,
    'ssl_deploy_certs'                  => $ssl_deploy_certs,
    'ssl_set_cert_paths'                => $ssl_set_cert_paths,
    'ssl_listen_address'                => $ssl_listen_address,
    'ssl_listen_port'                   => $ssl_listen_port,
    'cipher_suites'                     => join($cipher_suites, ','),
    'disable_ssl'                       => $disable_ssl,
    'manage_package_repo'               => $manage_package_repo,
    'database_password'                 => $database_password,
    'read_database_username'            => $read_database_username,
    'read_database_password'            => $read_database_password,
    'read_database_name'                => $read_database_name,
    'read_database_jdbc_ssl_properties' => $_read_database_jdbc_ssl_properties,
    'manage_firewall'                   => ($manage_firewall and !($_simp_manage_firewall)),
    'java_args'                         => $_java_args,
    'automatic_dlo_cleanup'             => $automatic_dlo_cleanup,
    'dlo_max_age'                       => $dlo_max_age,
    'postgres_version'                  => $_postgres_version,
    'disable_update_checking'           => $disable_update_checking,
  }

  class { 'openvoxdb': * => $_my_defaults }

  # puppetserver's service belongs to pupmod, and this class reloads it when
  # puppetdb.conf changes (below, with manage_puppetserver). So
  # openvoxdb::master::config must not declare or restart Service[puppetserver].
  class { 'openvoxdb::master::config':
    restart_puppet => false,
  }

  if defined(Class['openvoxdb::master::puppetdb_conf']) {
    # When openvoxdb::master::config::manage_config is true (the default),
    # puppetdb.conf is managed using the inifile module, which creates
    # the file if it doesn't exist without explicitly setting ownership
    # and permissions.  To ensure the file is usable, no matter what the
    # umask of is of the process creating it, set the ownership and
    # permissions here.
    #
    # This smells like an upstream issue, and other have agreed
    # https://tickets.puppetlabs.com/browse/MODULES-5391
    # If openvoxdb gets updated, watch out for duplicate
    # declaration errors for this file resource.
    file { "${openvoxdb::master::puppetdb_conf::puppet_confdir}/puppetdb.conf":
      ensure => file,
      owner  => 'root',
      group  => 'root',
      mode   => '0644',
    }
  }

  file { $java_tmpdir:
    ensure  => 'directory',
    owner   => 'puppetdb',
    group   => 'puppetdb',
    mode    => '0640',
    # The package creates the puppetdb user and the parent directory
    require => Package[$openvoxdb::puppetdb_package],
    before  => Service[$openvoxdb::puppetdb_service],
  }

  # The classes whose files puppetserver reads, so a change to one reloads it
  $_reload_triggers = ['openvoxdb::master::puppetdb_conf', 'openvoxdb::master::routes'].filter |$_class| {
    defined(Class[$_class])
  }.map |$_class| {
    Class[$_class]
  }

  if $manage_puppetserver and !empty($_reload_triggers) {
    # We will need to restart the puppet master service if certain config
    # files are changed, so here we make sure it's in the catalog.
    include 'pupmod::master::base'
    $_reload_triggers ~> Class['pupmod::master::base']

    # pupmod::master::base only reloads puppetserver (and installs the reload
    # helper script) when its `helper_scripts` parameter is true, which is no
    # longer the default as of pupmod 13.0.0. Releases before 13 always did.
    $_helper_scripts = getvar('pupmod::master::base::helper_scripts') ? {
      false   => false,
      default => true,
    }

    unless $_helper_scripts {
      exec { 'simp_puppetdb_puppetserver_reload':
        command     => '/opt/puppetlabs/bin/puppetserver reload',
        onlyif      => "/usr/bin/systemctl is-active --quiet ${pupmod::master::service::service_name}",
        refreshonly => true,
        subscribe   => $_reload_triggers,
      }
    }
  }

  # We need to do this to make PuppetDB use the system puppet certificates
  if $use_puppet_ssl_certs {
    File<| title == $openvoxdb::ssl_key_path |> {
      content   => undef,
      show_diff => false,
      source    => "file://${facts['puppet_settings']['main']['hostprivkey']}"
    }
    File<| title == $openvoxdb::ssl_cert_path |> {
      content   => undef,
      show_diff => false,
      source    => "file://${facts['puppet_settings']['main']['hostcert']}"
    }
    File<| title == $openvoxdb::ssl_ca_cert_path |> {
      content   => undef,
      show_diff => false,
      source    => "file://${facts['puppet_settings']['main']['localcacert']}"
    }
  }

  # Don't fight with the Puppet firewall module
  if $_simp_manage_firewall {
    include 'iptables'

    iptables::listen::tcp_stateful { 'puppetdb':
      dports       => [$openvoxdb::ssl_listen_port],
      trusted_nets => $trusted_nets,
      # Need this for the auto-connect test script
      before       => Service[$openvoxdb::puppetdb_service],
    }
  }
}
