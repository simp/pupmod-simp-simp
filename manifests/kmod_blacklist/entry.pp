# @summary Manage the `blacklist` line for one module of `simp::kmod_blacklist`
#
# Takes the same parameters as puppet/kmod's `kmod::blacklist`, so
# `simp::kmod_blacklist::modules` options are validated the same way. Unlike
# `kmod::blacklist` since voxpupuli/puppet-kmod#149, it writes only the
# `blacklist` line, never `install <module> /bin/false`. modprobe uses the
# first `install` line it reads, and `blacklist.conf` sorts before
# `zz_simp_disable.conf` and most site override files, so that line would
# replace the class's `install` command and block local overrides.
#
# @param ensure
#   Whether the `blacklist` line is present
#
# @param file
#   The file that holds the `blacklist` line
#
# @api private
define simp::kmod_blacklist::entry (
  Enum['present', 'absent'] $ensure = 'present',
  Stdlib::Unixpath          $file   = '/etc/modprobe.d/blacklist.conf',
) {
  assert_private()

  kmod::setting { "simp::kmod_blacklist ${title}":
    ensure   => $ensure,
    module   => $title,
    file     => $file,
    category => 'blacklist',
  }
}
