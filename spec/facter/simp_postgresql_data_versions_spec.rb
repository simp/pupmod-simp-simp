require 'spec_helper'

describe 'simp_postgresql_data_versions' do
  let(:pattern) { '/var/lib/pgsql/{,*/}data/PG_VERSION' }

  before :each do
    allow(Facter.fact(:kernel)).to receive(:value).and_return('Linux')
    allow(Dir).to receive(:glob).and_call_original
    allow(File).to receive(:read).and_call_original
    LegacyFacter.collection.load(:simp_postgresql_data_versions)
  end

  after :each do
    LegacyFacter.clear
  end

  context 'with no cluster' do
    before(:each) { allow(Dir).to receive(:glob).with(pattern).and_return([]) }

    it 'is not set' do
      expect(LegacyFacter.fact(:simp_postgresql_data_versions).value).to be_nil
    end
  end

  context 'with PGDG and distribution clusters' do
    before :each do
      allow(Dir).to receive(:glob).with(pattern).and_return(
        [
          '/var/lib/pgsql/data/PG_VERSION',
          '/var/lib/pgsql/9.6/data/PG_VERSION',
          '/var/lib/pgsql/17/data/PG_VERSION',
          '/var/lib/pgsql/17-old/data/PG_VERSION',
        ],
      )
      allow(File).to receive(:read).with('/var/lib/pgsql/data/PG_VERSION').and_return("13\n")
      allow(File).to receive(:read).with('/var/lib/pgsql/9.6/data/PG_VERSION').and_return("9.6\n")
      allow(File).to receive(:read).with('/var/lib/pgsql/17/data/PG_VERSION').and_return("17\n")
      allow(File).to receive(:read).with('/var/lib/pgsql/17-old/data/PG_VERSION').and_return("17\n")
    end

    it 'returns each major version once, sorted' do
      expect(LegacyFacter.fact(:simp_postgresql_data_versions).value).to eql(['13', '17', '9.6'])
    end
  end

  context 'when a PG_VERSION file cannot be read' do
    before :each do
      allow(Dir).to receive(:glob).with(pattern).and_return(['/var/lib/pgsql/14/data/PG_VERSION'])
      allow(File).to receive(:read).with('/var/lib/pgsql/14/data/PG_VERSION').and_raise(Errno::EACCES)
    end

    it 'is not set' do
      expect(LegacyFacter.fact(:simp_postgresql_data_versions).value).to be_nil
    end
  end
end
