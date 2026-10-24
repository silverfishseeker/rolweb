class InfoController < ApplicationController
    
    configure_access level: :unlogged

    def home
        @clase_image = error_coalesce{ Clase.where(oculto: false).joins(:image_attachment).order("RANDOM()").first.image }
        @habilidad_image = error_coalesce{ Habilidad.joins(:image_attachment).order("RANDOM()").first.image }
        @item_image = error_coalesce{ Item.joins(:image_attachment).order("RANDOM()").first.image }
        @carousel_images = Picture.order("RANDOM()").limit(10).map(&:image)
    end

    def get_random_element
        models = [Clase, Habilidad, Item]

        while models.any?
            model = models.delete(models.sample)
            element = model.order("RANDOM()").first
            break unless element.nil?
        end

        if element.nil?
            render plain: "No se encontró ningún elemento", status: :not_found
        else
            render partial: element, locals: {
                Clase    => { clase: element },
                Habilidad => { habil: element },
                Item     => { item: element }
            }[model]
        end
    end

    def estadosAlterados
        @xs = Estadoalterado.all
    end

    def arbol
    end

    def rangosInfo
    end
end
