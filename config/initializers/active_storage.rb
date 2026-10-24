# Los blobs inline llevan su nombre en Content-Disposition: el navegador lo propone al guardar
ActiveSupport.on_load(:active_storage_blob) do
  prepend(Module.new do
    def service_metadata
      metadata = super
      metadata[:disposition] ? metadata : metadata.merge(disposition: :inline, filename: filename)
    end
  end)
end

# Si el bucket no existe se crea al arrancar
Rails.application.config.after_initialize do
  if EnvVars["IMAGE_STORAGE_BACKEND"] == "s3"
    bucket = ActiveStorage::Blob.service.bucket
    begin
      unless bucket.exists?
        bucket.create
        begin
          bucket.policy.put(policy: {
            Version: "2012-10-17",
            Statement: [{
              Effect: "Allow",
              Principal: "*",
              Action: "s3:GetObject",
              Resource: "arn:aws:s3:::#{bucket.name}/*"
            }]
          }.to_json) # Activar lectura pública para que se vean las imágenes
        rescue Aws::S3::Errors::ServiceError => e
          Rails.logger.warn "Se creó el bucket #{bucket.name} pero " +
              "no se pudo activar su lectura pública (#{e.code}): #{e.message}. " +
              "Actívala en el panel del servicio para que se vean las imágenes."
        end
      end
    rescue Seahorse::Client::NetworkingError, Aws::S3::Errors::ServiceError => e
      if e.is_a?(Aws::S3::Errors::ServiceError) && e.context.http_response.status_code < 500 # el servicio rechaza la petición: configuración errónea
        raise "No se pudo comprobar/crear el bucket #{bucket.name} en S3 "+
            "(#{e.code}): #{e.message}. Comprueba que el endpoint y las " +
            "credenciales son correctas y que el bucket no existe ya en otro sitio."
      end
      Rails.logger.error "No se pudo comprobar el bucket #{bucket.name} en S3, " +
          "el servicio no está disponible: #{e.message}" # red caída o 5xx: no se interrumpe el arranque
    end
  end
end
