require "mini_magick"

module HasOneImage
  extend ActiveSupport::Concern

  MODES = [:none, :cut_to_fit, :original]

  class_methods do
    def has_one_image(name = :image, mode: :none)
      raise "HasOneImage: Modo no soportado: #{mode}" unless MODES.include?(mode)

      has_one_attached name

      define_method("#{name}=") do |file|
        raise "HasOneImage: Se esperaba un archivo subido, llegó #{file.class}" unless file.respond_to?(:tempfile)

        image = MiniMagick::Image.new(file.tempfile.path)
        image.validate!

        formato = image["%m"].downcase
        if mode != :original && formato != "gif"
          was_trimmed = false
          if mode == :cut_to_fit
            old_width, old_height = image.width, image.height
            image.mogrify do |m|
              m.trim
              m.repage.+
            end
            was_trimmed = old_width != image.width || old_height != image.height
          end

          if formato != "webp" || was_trimmed
            tmpfile = Tempfile.new(["converted-", ".webp"], binmode: true)
            MiniMagick.convert do |convert| # image.format borraría el original y dejaría un .webp suelto
              convert << "#{image.path}[0]"
              convert.quality Rails.application.config.webp_quality
              convert << tmpfile.path
            end
            file = ActionDispatch::Http::UploadedFile.new(
              filename: "#{File.basename(file.original_filename, '.*')}.webp",
              type: "image/webp",
              tempfile: tmpfile
            )
          end
        end
        
        super(file)
      end

      define_method("remove_#{name}!") { public_send(name).purge } # para remove_attribute_if_checked
    end
  end
end
