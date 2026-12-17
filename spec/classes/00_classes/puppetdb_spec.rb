require 'spec_helper'

describe 'simp::puppetdb' do
  around(:each) do |example|
    fips_mode_save = OpenSSL.fips_mode if OpenSSL.respond_to?(:fips_mode)
    OpenSSL.fips_mode = false if OpenSSL.respond_to?(:fips_mode)
    example.run
    OpenSSL.fips_mode = fips_mode_save if OpenSSL.respond_to?(:fips_mode)
  end

  context 'supported operating systems' do
    on_supported_os.each do |os, os_facts|
      context "on #{os}" do
        if os_facts[:kernel] == 'windows'
          let(:facts) { os_facts }
          it { expect { is_expected.to compile.with_all_deps }.to raise_error(%r{'windows .+' is not supported}) }
        else
          let(:facts) do
            {
              serversettings: Puppet.version,
              serverversion: Puppet.version,
              puppet_settings: { 'main' => { 'hostprivkey' => 'blah' } },
            }.merge(os_facts)
          end

          # EL8's newest PostgreSQL module stream is 16
          let(:default_postgres_version) { (os_facts[:os][:release][:major] == '8') ? '16' : '17' }

          let(:expected_ciphers) do
            if os_facts[:os][:release][:major] == '7'
              [
                'TLS_ECDH_RSA_WITH_AES_256_GCM_SHA384',
                'TLS_ECDH_RSA_WITH_AES_256_CBC_SHA384',
                'TLS_ECDH_RSA_WITH_AES_256_CBC_SHA',
                'TLS_ECDH_RSA_WITH_AES_128_GCM_SHA256',
                'TLS_ECDH_RSA_WITH_AES_128_CBC_SHA256',
                'TLS_ECDH_RSA_WITH_AES_128_CBC_SHA',
                'TLS_ECDHE_RSA_WITH_AES_256_GCM_SHA384',
                'TLS_ECDHE_RSA_WITH_AES_256_CBC_SHA384',
                'TLS_ECDHE_RSA_WITH_AES_256_CBC_SHA',
                'TLS_ECDHE_RSA_WITH_AES_128_GCM_SHA256',
                'TLS_ECDHE_RSA_WITH_AES_128_CBC_SHA256',
                'TLS_ECDHE_RSA_WITH_AES_128_CBC_SHA',
                'TLS_ECDHE_ECDSA_WITH_AES_256_GCM_SHA384',
                'TLS_ECDHE_ECDSA_WITH_AES_256_CBC_SHA384',
                'TLS_ECDHE_ECDSA_WITH_AES_256_CBC_SHA',
                'TLS_ECDHE_ECDSA_WITH_AES_128_GCM_SHA256',
                'TLS_ECDHE_ECDSA_WITH_AES_128_CBC_SHA256',
                'TLS_ECDHE_ECDSA_WITH_AES_128_CBC_SHA',
                'TLS_ECDH_ECDSA_WITH_AES_256_GCM_SHA384',
                'TLS_ECDH_ECDSA_WITH_AES_256_CBC_SHA384',
                'TLS_ECDH_ECDSA_WITH_AES_256_CBC_SHA',
                'TLS_ECDH_ECDSA_WITH_AES_128_GCM_SHA256',
                'TLS_ECDH_ECDSA_WITH_AES_128_CBC_SHA256',
                'TLS_ECDH_ECDSA_WITH_AES_128_CBC_SHA',
                'TLS_DHE_RSA_WITH_AES_256_GCM_SHA384',
                'TLS_DHE_RSA_WITH_AES_256_CBC_SHA256',
                'TLS_DHE_RSA_WITH_AES_256_CBC_SHA',
                'TLS_DHE_RSA_WITH_AES_128_GCM_SHA256',
                'TLS_DHE_RSA_WITH_AES_128_CBC_SHA256',
                'TLS_DHE_RSA_WITH_AES_128_CBC_SHA',
                'TLS_RSA_WITH_AES_256_GCM_SHA384',
                'TLS_RSA_WITH_AES_256_CBC_SHA256',
                'TLS_RSA_WITH_AES_256_CBC_SHA',
                'TLS_RSA_WITH_AES_128_GCM_SHA256',
                'TLS_RSA_WITH_AES_128_CBC_SHA256',
                'TLS_RSA_WITH_AES_128_CBC_SHA',
                'TLS_DHE_DSS_WITH_AES_256_GCM_SHA384',
                'TLS_DHE_DSS_WITH_AES_256_CBC_SHA256',
                'TLS_DHE_DSS_WITH_AES_256_CBC_SHA',
                'TLS_DHE_DSS_WITH_AES_128_GCM_SHA256',
                'TLS_DHE_DSS_WITH_AES_128_CBC_SHA256',
                'TLS_DHE_DSS_WITH_AES_128_CBC_SHA',
                'TLS_EMPTY_RENEGOTIATION_INFO_SCSV',
              ].join(',')
            else
              [
                'TLS_ECDHE_RSA_WITH_AES_256_GCM_SHA384',
                'TLS_ECDHE_RSA_WITH_AES_256_CBC_SHA384',
                'TLS_ECDHE_RSA_WITH_AES_256_CBC_SHA',
                'TLS_ECDHE_RSA_WITH_AES_128_GCM_SHA256',
                'TLS_ECDHE_RSA_WITH_AES_128_CBC_SHA256',
                'TLS_ECDHE_RSA_WITH_AES_128_CBC_SHA',
                'TLS_ECDHE_ECDSA_WITH_AES_256_GCM_SHA384',
                'TLS_ECDHE_ECDSA_WITH_AES_256_CBC_SHA384',
                'TLS_ECDHE_ECDSA_WITH_AES_256_CBC_SHA',
                'TLS_ECDHE_ECDSA_WITH_AES_128_GCM_SHA256',
                'TLS_ECDHE_ECDSA_WITH_AES_128_CBC_SHA256',
                'TLS_ECDHE_ECDSA_WITH_AES_128_CBC_SHA',
                'TLS_DHE_RSA_WITH_AES_256_GCM_SHA384',
                'TLS_DHE_RSA_WITH_AES_256_CBC_SHA256',
                'TLS_DHE_RSA_WITH_AES_256_CBC_SHA',
                'TLS_DHE_RSA_WITH_AES_128_GCM_SHA256',
                'TLS_DHE_RSA_WITH_AES_128_CBC_SHA256',
                'TLS_DHE_RSA_WITH_AES_128_CBC_SHA',
                'TLS_EMPTY_RENEGOTIATION_INFO_SCSV',
              ].join(',')
            end
          end

          context 'with default parameters' do
            let(:hieradata) { 'simp__puppetdb' }

            it { is_expected.to compile.with_all_deps }
            it { is_expected.to contain_class('simp::puppetdb') }
            it {
              is_expected.to contain_class('openvoxdb').with(
                listen_address: '127.0.0.1',
                listen_port: 8138,
                open_listen_port: false,
                ssl_deploy_certs: true,
                ssl_set_cert_paths: true,
                ssl_listen_address: '0.0.0.0',
                ssl_listen_port: 8139,
                cipher_suites: expected_ciphers,
                disable_ssl: false,
                manage_package_repo: false,
                #            :database_password      => varies from run-to-run
                read_database_username: 'simp_puppetdb',
                #            :read_database_password => varies from run-to-run
                read_database_name: 'simp_puppetdb',
                read_database_jdbc_ssl_properties: '?ssl=true',
                manage_firewall: false,
                #            :java_args              => Xmx & Xms vary because of OS memory differences in facts
                automatic_dlo_cleanup: true,
                disable_update_checking: true,
                dlo_max_age: 90,
                postgres_version: default_postgres_version,
              )
            }
            it { is_expected.to contain_package('openvoxdb').with_ensure('present') }
            it { is_expected.to contain_package('openvoxdb-termini') }
            it { is_expected.not_to contain_package('puppetdb') }
            it { is_expected.not_to contain_package('puppetdb-termini') }

            unless os_facts[:systemd]
              it { is_expected.to contain_cron__user('puppetdb') }
            end

            it { is_expected.to contain_class('openvoxdb::master::config').with_restart_puppet(false) }
            it { is_expected.not_to contain_service('puppetserver') }
            it {
              is_expected.to contain_file('/etc/puppetlabs/puppet/puppetdb.conf').with(
                owner: 'root',
                group: 'root',
                mode: '0644',
              )
            }
          end

          context 'with postgres_version => 15' do
            let(:params) { { postgres_version: '15' } }

            it { is_expected.to compile.with_all_deps }
            it { is_expected.to contain_class('openvoxdb').with_postgres_version('15') }
          end

          context 'with default_postgres_version => 15' do
            let(:params) { { default_postgres_version: '15' } }

            it { is_expected.to contain_class('openvoxdb').with_postgres_version('15') }

            context 'and a PostgreSQL 17 cluster already on the host' do
              let(:facts) { super().merge(simp_postgresql_data_versions: ['17']) }

              it { is_expected.to compile.and_raise_error(%r{PostgreSQL 17 is already initialized.*the default is 15}m) }
            end
          end

          context 'with a PostgreSQL 14 cluster already on the host' do
            let(:facts) { super().merge(simp_postgresql_data_versions: ['14']) }

            context 'and postgres_version unset' do
              it { is_expected.to compile.and_raise_error(%r{PostgreSQL 14 is already initialized.*Set simp::puppetdb::postgres_version}m) }
            end

            context 'and postgres_version => 14' do
              let(:params) { { postgres_version: '14' } }

              it { is_expected.to compile.with_all_deps }
              it { is_expected.to contain_class('openvoxdb').with_postgres_version('14') }
            end

            context 'and the database server is not managed here' do
              let(:hieradata) { 'simp__puppetdb_unmanaged_dbserver' }

              it { is_expected.to compile.with_all_deps }
            end
          end

          context 'with PostgreSQL 14 and default version clusters already on the host' do
            let(:facts) { super().merge(simp_postgresql_data_versions: ['14', default_postgres_version]) }

            it { is_expected.to compile.with_all_deps }
            it { is_expected.to contain_class('openvoxdb').with_postgres_version(default_postgres_version) }
          end

          context 'with no cluster on the host' do
            it { is_expected.to contain_class('openvoxdb').with_postgres_version(default_postgres_version) }
          end

          context 'with dlo_max_age => 30' do
            let(:hieradata) { 'simp__puppetdb' }
            let(:params) { { dlo_max_age: 30 } }

            it { is_expected.to compile.with_all_deps }
            it { is_expected.to contain_class('openvoxdb').with_dlo_max_age(30) }
          end

          context 'with dlo_max_age => 0' do
            let(:hieradata) { 'simp__puppetdb' }
            let(:params) { { dlo_max_age: 0 } }

            it { is_expected.to compile.and_raise_error(%r{dlo_max_age}) }
          end

          context 'with a percentage java_max_memory' do
            let(:hieradata) { 'simp__puppetdb' }
            let(:params) { { java_max_memory: '40%' } }
            let(:expected_xmx) do
              "#{(os_facts[:memory][:system][:total_bytes].to_f / 1_048_576 * 0.40).round}m"
            end

            it { is_expected.to compile.with_all_deps }
            it 'computes -Xmx from the system memory fact' do
              java_args = catalogue.resource('Class[openvoxdb]')[:java_args]
              expect(java_args['-Xmx']).to eq(expected_xmx)
            end
          end

          context 'with an absolute java_max_memory' do
            let(:hieradata) { 'simp__puppetdb' }
            let(:params) { { java_max_memory: '2g' } }

            it { is_expected.to compile.with_all_deps }
            it 'passes -Xmx through verbatim' do
              java_args = catalogue.resource('Class[openvoxdb]')[:java_args]
              expect(java_args['-Xmx']).to eq('2g')
            end
          end

          context 'with read_database_ssl = true' do
            let(:hieradata) { 'simp__puppetdb' }
            let(:params) { { read_database_ssl: true } }

            it { is_expected.to compile.with_all_deps }
            it { is_expected.to contain_class('openvoxdb').with_read_database_jdbc_ssl_properties('?ssl=true') }
          end

          context 'with read_database_ssl = false' do
            let(:hieradata) { 'simp__puppetdb' }
            let(:params) { { read_database_ssl: false } }

            it { is_expected.to compile.with_all_deps }
            it { is_expected.to contain_class('openvoxdb').with_read_database_jdbc_ssl_properties('') }
          end

          context 'with use_puppet_ssl_certs => false' do
            let(:hieradata) { 'simp__puppetdb' }
            let(:params) do
              {
                use_puppet_ssl_certs: false,
              }
            end

            it { is_expected.to compile.with_all_deps }
            it { is_expected.to contain_class('simp::puppetdb') }
            it { is_expected.to contain_class('openvoxdb::master::config') }
            it { is_expected.to contain_class('pupmod::master::base') }
            it { is_expected.to contain_class('openvoxdb::master::puppetdb_conf') }
            it {
              is_expected.to contain_file('/etc/puppetlabs/puppet/puppetdb.conf').with(
                owner: 'root',
                group: 'root',
                mode: '0644',
              )
            }
            it { is_expected.to contain_class('openvoxdb::master::puppetdb_conf').that_notifies('Class[pupmod::master::base]') }
            it { is_expected.to contain_exec('simp_puppetdb_puppetserver_reload').with_refreshonly(true) }
            it { is_expected.to contain_exec('simp_puppetdb_puppetserver_reload').that_subscribes_to('Class[openvoxdb::master::puppetdb_conf]') }
            it { is_expected.to contain_class('openvoxdb::master::routes').that_notifies('Class[pupmod::master::base]') }
            it { is_expected.to contain_exec('simp_puppetdb_puppetserver_reload').that_subscribes_to('Class[openvoxdb::master::routes]') }
            it { is_expected.not_to contain_exec('puppetserver_reload') }
          end

          context 'with openvoxdb::master::config::manage_routes => false' do
            let(:hieradata) { 'simp__puppetdb_no_routes' }
            let(:params) { { use_puppet_ssl_certs: false } }

            it { is_expected.to compile.with_all_deps }
            it { is_expected.not_to contain_class('openvoxdb::master::routes') }
            it { is_expected.to contain_class('openvoxdb::master::puppetdb_conf').that_notifies('Class[pupmod::master::base]') }
            it { is_expected.to contain_exec('simp_puppetdb_puppetserver_reload').that_subscribes_to('Class[openvoxdb::master::puppetdb_conf]') }
          end

          context 'with use_puppet_ssl_certs => false and pupmod::master::base::helper_scripts => true' do
            let(:hieradata) { 'simp__puppetdb' }
            let(:params) do
              {
                use_puppet_ssl_certs: false,
              }
            end
            let(:pre_condition) { "class { 'pupmod::master::base': helper_scripts => true }" }

            it { is_expected.to compile.with_all_deps }
            it { is_expected.to contain_exec('puppetserver_reload') }
            it { is_expected.not_to contain_exec('simp_puppetdb_puppetserver_reload') }
          end

          context 'with use_puppet_ssl_certs => false and manage_puppetserver => false' do
            let(:hieradata) { 'simp__puppetdb' }
            let(:params) do
              {
                use_puppet_ssl_certs: false,
                manage_puppetserver: false,
              }
            end

            it { is_expected.to compile.with_all_deps }
            it { is_expected.to contain_class('openvoxdb::master::puppetdb_conf') }
            it { is_expected.not_to contain_class('openvoxdb::master::puppetdb_conf').that_notifies('Class[pupmod::master::base]') }
            it { is_expected.not_to contain_class('pupmod::master::base') }
            it { is_expected.not_to contain_service('puppetserver') }
          end

          context 'with pupmod managing the puppetserver service' do
            let(:hieradata) { 'simp__puppetdb_pupmod_service' }

            it { is_expected.to compile.with_all_deps }
            it { is_expected.to contain_class('pupmod::master::service') }
            it { is_expected.to contain_service('puppetserver').with_ensure('running').with_enable(true) }
            it { is_expected.to contain_class('openvoxdb::master::puppetdb_conf').that_notifies('Class[pupmod::master::base]') }
            it { is_expected.not_to contain_class('openvoxdb::master::puppetdb_conf').that_notifies('Service[puppetserver]') }
          end

          context 'with openvoxdb::master::config::manage_config: false' do
            let(:hieradata) { 'simp_puppetdb_manage_config_false' }
            let(:params) do
              {
                use_puppet_ssl_certs: false,
              }
            end

            it { is_expected.to compile.with_all_deps }
            it { is_expected.not_to contain_file('/etc/puppetlabs/puppet/puppetdb.conf') }
            it { is_expected.not_to contain_class('openvoxdb::master::puppetdb_conf') }
            it { is_expected.to contain_class('openvoxdb::master::routes').that_notifies('Class[pupmod::master::base]') }
          end

          context 'with openvoxdb::master::config manage_config and manage_routes both false' do
            let(:hieradata) { 'simp_puppetdb_manage_nothing' }
            let(:params) { { use_puppet_ssl_certs: false } }

            it { is_expected.to compile.with_all_deps }
            it { is_expected.not_to contain_class('openvoxdb::master::routes') }
            it { is_expected.not_to contain_class('pupmod::master::base') }
            it { is_expected.not_to contain_exec('simp_puppetdb_puppetserver_reload') }
          end
        end
      end
    end
  end
end
