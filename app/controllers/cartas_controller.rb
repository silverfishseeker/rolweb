class CartasController < ApplicationController
  configure_access :show, level: :unlogged

  CARTAS = {
    "Habilidad" => { model: Habilidad, partial: "habilidads/habilidad", local: :habil },
    "Clase"     => { model: Clase,     partial: "clases/clase",         local: :clase },
    "Item"      => { model: Item,      partial: "items/item",           local: :item },
    "Picture"   => { model: Picture,   partial: "pictures/picture",     local: :x },
    "Mob"       => { model: Mob,       partial: "mobs/mob",             local: :mob },
    "Personaje" => { model: Personaje, partial: "personajes/personaje", local: :personaje },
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
