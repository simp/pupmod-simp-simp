# @summary Options for one entry of `simp::kmod_blacklist::modules`
#
# An empty Hash means `{ ensure => present }` with the blacklist entry in
# `/etc/modprobe.d/blacklist.conf`. New options are added here as Optional
# keys, so existing data keeps validating.
type Simp::KmodBlacklistOptions = Struct[{
  Optional['ensure'] => Enum['present', 'absent'],
  Optional['file']   => Stdlib::Unixpath,
}]
