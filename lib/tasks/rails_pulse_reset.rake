namespace :rails_pulse do
  desc "Drop and recreate all RailsPulse tables with latest schema"
  task reset: :environment do
    puts "\n⚠️  WARNING: This will drop all RailsPulse tables and delete all monitoring data!"
    puts "This operation cannot be undone.\n\n"

    if Rails.env.production?
      print "Type 'DELETE ALL DATA' to confirm: "
      confirmation = STDIN.gets.chomp
      unless confirmation == "DELETE ALL DATA"
        puts "Reset cancelled."
        exit
      end
    end

    connection = if defined?(RailsPulse::ApplicationRecord)
                   RailsPulse::ApplicationRecord.connection
                 else
                   ActiveRecord::Base.connection
                 end

    puts "\n🗑️  Dropping RailsPulse tables..."

    # Drop tables in correct order (respecting foreign keys)
    tables = [
      :rails_pulse_operations,
      :rails_pulse_summaries,
      :rails_pulse_requests,
      :rails_pulse_routes,
      :rails_pulse_queries
    ]

    tables.each do |table|
      if connection.table_exists?(table)
        connection.drop_table(table, if_exists: true, force: :cascade)
        puts "  ✓ Dropped #{table}"
      else
        puts "  - #{table} (didn't exist)"
      end
    end

    puts "\n📥 Loading RailsPulse schema..."
    schema_file = Rails.root.join("db/rails_pulse_schema.rb")

    if File.exist?(schema_file)
      load schema_file
      RailsPulse::Schema.call(connection)
      puts "  ✓ Schema loaded successfully"
      
      # Verify tables were created
      created_tables = tables.select { |t| connection.table_exists?(t) }
      puts "\n✅ RailsPulse reset complete!"
      puts "   Created #{created_tables.size} tables with latest schema"
      puts "   Monitoring will resume automatically"
    else
      puts "\n❌ ERROR: Schema file not found at #{schema_file}"
      puts "   Make sure you've run: rails generate rails_pulse:install"
      exit 1
    end
  end
end
