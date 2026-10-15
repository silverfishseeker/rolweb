# On include, the model must define `ordenado_lists` returning pairs [entidad, list]
module Ordenable
  extend ActiveSupport::Concern

  included do
    has_many :ordenados, as: :ordenable, dependent: :destroy, autosave: true

    after_create do
      Array(ordenado_lists).each do |entidad, list|
        begin
          Ordenado.transaction(requires_new: true) do
            position = @pending_orden&.dig(list) || (Ordenado.where(entidad: entidad, list: list).minimum(:position) || 0) - 1
            ordenados.create!(entidad: entidad, list: list, position: position)
          end
        rescue ActiveRecord::RecordNotUnique # Condición de carrera
          (tries = (tries || 0) + 1) < 10 ? retry : raise
        end
      end
    end
  end

  def ordenado_for(list = ordenado_lists.first.last)
    ordenados.find { |o| o.list.to_sym == list.to_sym }
  end

  def ordenado_position(list = ordenado_lists.first.last)
    ordenado_for(list)&.position || -Float::INFINITY
  end

  def set_orden(list = ordenado_lists.first.last, position)
    if existing = ordenado_for(list)
      existing.position = position
    else
      (@pending_orden ||= {})[list] = position
    end
  end
end
