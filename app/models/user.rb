class User < ApplicationRecord
  # atributes:
  #   email, nombre
  #   encrypted_password, reset_password_token, reset_password_sent_at
  #   remember_created_at, rango
  
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable,
         :confirmable

  validates :nombre,
    presence:   { message: "no puede estar vacío." },
    uniqueness: { message: "ya está registrado, elige otro." }

  validate on: :update do
    if email_changed? && self.persisted?
      errors.add(:email, "no se puede cambiar una vez registrado.")
    end
  end

  validates :rango, inclusion: {
    in: AccessControl::VALID_RANGE,
    message: "no es un rango válido."
  }

  after_initialize if: :new_record? do
    self.rango = AccessControl::LVS[:player]
  end


  has_one_image

  has_many :personajes, dependent: :destroy
  has_many :partidas_propias, class_name: "Mesa::Partida", dependent: :destroy
  has_and_belongs_to_many :personajegroups

  # Aquellas en las que tiene algún personaje en un grupo de la partida
  def partidas_participando
    Mesa::Partida.where(id: Mesa::Partida.joins(personajegroups: :personajes).where(personajes: { user_id: id }).select(:id))
  end

  # Las que posee o en las que participa
  def partidas
    Mesa::Partida.where(user_id: id).or(partidas_participando)
  end

  def rango_nombre
    AccessControl::LEVELS_NAMES[rango] || "Inválido"
  end
end
