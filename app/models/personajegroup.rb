class Personajegroup < ApplicationRecord
  # attributes: nombre
  
  has_many :personajes, dependent: :nullify
  has_and_belongs_to_many :users
  has_and_belongs_to_many :partidas, class_name: "Mesa::Partida", join_table: "mesa_partidas_personajegroups", association_foreign_key: "partida_id"

  validates :nombre, presence: true, uniqueness: { message: "ya existe otro grupo con ese nombre." }

end
