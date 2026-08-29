# Endpoint único para servir la carta perezosa de cualquier modelo, en vez de
# tener una acción "carta" por cada controlador de modelo. Recibe el modelo, el
# id, y (opcionalmente) un list_id de CartaCache para evitar volver a consultar
# la BD si el registro sigue en la lista que lo cacheó.
class CartasController < ApplicationController
  configure_access :show, level: :unlogged

  # Whitelist de modelos servibles por esta ruta: qué partial renderiza su carta
  # y bajo qué nombre de local espera el registro (algunos partials no usan el
  # nombre "estándar", p.ej. habilidads/_habilidad espera `habil`, no `habilidad`).
  CARTAS = {
    "Habilidad" => { model: Habilidad, partial: "habilidads/habilidad", local: :habil },
    "Clase"     => { model: Clase,     partial: "clases/clase",         local: :clase },
    "Item"      => { model: Item,      partial: "items/item",           local: :item },
  }.freeze

  def show
    config = CARTAS[params[:model]]
    raise ActionController::RoutingError, "Modelo no soportado: #{params[:model]}" unless config

    id = params[:id].to_i
    @model = params[:model]
    @record = CartaCache.fetch(params[:list_id], id) || config[:model].find(id)
    @config = config

    render layout: false
  end
end
