class Categ < ApplicationRecord
    # atributes: nombre
    has_and_belongs_to_many :items
    has_and_belongs_to_many :items_por_coste, -> { order(coste: :asc, nombre: :asc) }, class_name: "Item", join_table: "categs_items", foreign_key: "categ_id", association_foreign_key: "item_id"
    has_and_belongs_to_many :habilidads
    has_and_belongs_to_many :clases
    has_and_belongs_to_many :contextoloots
end
