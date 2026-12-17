# simp_postgresql_data_versions
#
# Returns the PostgreSQL major versions of the clusters already initialized on
# this host, read from the `PG_VERSION` file in each data directory.
#
# Both layouts are checked: `/var/lib/pgsql/data` (the distribution package)
# and `/var/lib/pgsql/<version>/data` (the PGDG packages).
#
# @return [Array<String>] The sorted, unique versions, such as `['14', '17']`.
#   The fact is not set when no cluster exists.
#
#   * Is confined to Linux.
#   * Only reads files, so it is safe during a noop run.
#
Facter.add('simp_postgresql_data_versions') do
  confine kernel: 'Linux'

  setcode do
    versions = Dir.glob('/var/lib/pgsql/{,*/}data/PG_VERSION').map { |file|
      begin
        File.read(file).strip
      rescue SystemCallError
        nil
      end
    }.compact.reject(&:empty?).uniq.sort

    versions.empty? ? nil : versions
  end
end
