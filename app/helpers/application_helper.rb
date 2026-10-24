module ApplicationHelper

  def importJS (*module_names)
    module_names.each do |module_name|
      content_for :page_js do
        concat content_tag(:div, "", data: { js: module_name })
      end
    end
  end

  def only_admin_content
    yield if controller.has_level? :admin
  end

  def only_superadmin_content
    yield if controller.has_level? :superadmin
  end

  def imagen_url(image)  # URL pública directa del bucket; image.url daría una firmada que caduca
    EnvVars["IMAGE_STORAGE_BACKEND"] == "s3" ? "#{EnvVars["S3_PUBLIC_URL"]}/#{image.key}" : image.url
  end

  def documento_link_to(text, documento, **options)
    return text unless documento
    link_to text, documento_path(documento), **options
  end
end
