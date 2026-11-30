class Mesa::Partida < ApplicationRecord
  # attributes: nombre
  belongs_to :user
  has_and_belongs_to_many :personajegroups, join_table: "mesa_partidas_personajegroups", foreign_key: "partida_id"
end
