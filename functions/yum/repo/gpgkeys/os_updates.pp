# Build a list of GPG keys needed by a os_updates repo
#
# @return [Array<String>]
function simp::yum::repo::gpgkeys::os_updates() {
  $_major = Integer($facts['os']['release']['major'])

  case $facts['os']['name'] {
    'RedHat':      { $release_key = 'RPM-GPG-KEY-redhat-release' }
    'OracleLinux': { $release_key = 'RPM-GPG-KEY-oracle' }
    'CentOS':      {
      # CentOS Stream ships one key per major release: 9 and later use
      # the 'centosofficial' keys, and 10 and later the SHA256 one.
      $release_key = $_major ? {
        10      => 'RPM-GPG-KEY-centosofficial-SHA256',
        9       => 'RPM-GPG-KEY-centosofficial',
        default => "RPM-GPG-KEY-${facts['os']['name']}-${_major}",
      }
    }
    'Rocky':       { $release_key = "RPM-GPG-KEY-Rocky-${_major}" }
    'AlmaLinux':   {
      # EL8 AlmaLinux uses the unsuffixed name
      $release_key = $_major ? {
        8       => 'RPM-GPG-KEY-AlmaLinux',
        default => "RPM-GPG-KEY-AlmaLinux-${_major}",
      }
    }
    default:       { $release_key = "RPM-GPG-KEY-${facts['os']['name']}" }
  }
  [$release_key]
}
