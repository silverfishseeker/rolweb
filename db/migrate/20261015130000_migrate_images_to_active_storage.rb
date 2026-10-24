class MigrateImagesToActiveStorage < ActiveRecord::Migration[8.0]
  TABLES = {
    clases: "Clase",
    habilidads: "Habilidad",
    items: "Item",
    mobs: "Mob",
    pictures: "Picture",
    system_settings: "SystemSetting",
    users: "User"
  }

  # Los objetos del bucket se reutilizan con la misma key; solo se reescriben sus cabeceras
  def up
    service = ActiveStorage::Blob.service
    bucket = service.bucket
    service_name = Rails.configuration.active_storage.service.to_s

    TABLES.each do |table, record_type|
      next unless column_exists?(table, :image)

      select_rows("SELECT id, image FROM #{table} WHERE image IS NOT NULL AND image <> ''").each do |id, key|
        next if select_value(<<~SQL)
          SELECT 1 FROM active_storage_attachments
          WHERE name = 'image' AND record_type = #{quote(record_type)} AND record_id = #{id}
        SQL

        blob_id = select_value("SELECT id FROM active_storage_blobs WHERE key = #{quote(key)}")
        unless blob_id
          begin
            head = bucket.client.head_object(bucket: bucket.name, key: key)
          rescue Aws::S3::Errors::NotFound
            say "#{record_type}##{id}: no existe #{key} en el bucket, se omite"
            next
          end
          etag = head.etag.delete('"')
          checksum = etag.include?("-") ? nil : Base64.strict_encode64([etag].pack("H*")) # ETag multipart no es MD5
          nombre = Mail::Encodings.value_decode(head.metadata["nombre"] || key) # S3 devuelve los nombres no ASCII codificados (RFC 2047)
          blob_id = select_value(<<~SQL)
            INSERT INTO active_storage_blobs (key, filename, content_type, metadata, service_name, byte_size, checksum, created_at)
            VALUES (#{quote(key)}, #{quote(nombre)}, #{quote(head.content_type)},
              '{"identified":true,"analyzed":true}', #{quote(service_name)}, #{head.content_length}, #{quote(checksum)}, NOW())
            RETURNING id
          SQL

          # Cabecera con el nombre original y caché, como las subidas nuevas; se copia el objeto sobre sí mismo
          envio = ActiveStorage::Blob.new(filename: nombre, content_type: head.content_type).service_metadata
          bucket.object(key).copy_to(bucket.object(key),
            metadata_directive: "REPLACE", metadata: head.metadata, content_type: head.content_type,
            content_disposition: ActionDispatch::Http::ContentDisposition.format(disposition: envio[:disposition], filename: envio[:filename].sanitized),
            **service.upload_options.slice(:cache_control))
        end

        execute(<<~SQL)
          INSERT INTO active_storage_attachments (name, record_type, record_id, blob_id, created_at)
          VALUES ('image', #{quote(record_type)}, #{id}, #{blob_id}, NOW())
        SQL
      end

      remove_column table, :image
    end

    drop_table :images, if_exists: true
  end

  # Solo SQL: los objetos del bucket no se tocan
  def down
    unless table_exists?(:images)
      create_table :images do |t|
        t.binary :data
        t.timestamps
        t.string :nombre
      end
    end

    TABLES.each do |table, record_type|
      add_column table, :image, :string unless column_exists?(table, :image)
      execute(<<~SQL)
        UPDATE #{table} t SET image = b.key
        FROM active_storage_attachments a JOIN active_storage_blobs b ON b.id = a.blob_id
        WHERE a.name = 'image' AND a.record_type = #{quote(record_type)} AND a.record_id = t.id
      SQL
      execute("DELETE FROM active_storage_attachments WHERE name = 'image' AND record_type = #{quote(record_type)}")
    end

    execute(<<~SQL)
      DELETE FROM active_storage_blobs b
      WHERE NOT EXISTS (SELECT 1 FROM active_storage_attachments a WHERE a.blob_id = b.id)
    SQL
  end
end
