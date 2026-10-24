class Picture < ApplicationRecord
    # atributes: nombre
    has_one_image

    has_and_belongs_to_many :etiquets
    belongs_to :personaje, optional: true
end
