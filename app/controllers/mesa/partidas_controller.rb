class Mesa::PartidasController < ModelController
  configure_access level: :master
  configure_access :index, :show, level: :player

  helper_method :grupos_disponibles, :puede_gestionar?

  before_action :check_visible, only: :show
  before_action :check_gestion, only: %i[edit destroy]

  def tipo; Mesa::Partida end

  def model_params
    params.require(:mesa_partida).permit(:nombre)
  end

  def index
    @propias = current_user.partidas_propias if has_level?(:master)
    @participando = current_user.partidas_participando.where.not(user_id: current_user.id)
    @todas = Mesa::Partida.all if has_level?(:admin)
  end

  def create
    super do
      @x.user = current_user
      asignar_grupos
    end
  end

  def update
    super do
      raise "Solo el dueño de la partida puede modificarla." unless puede_gestionar?
      asignar_grupos
      nil
    end
  end

  private

  def check_visible
    return if has_level?(:admin) || current_user.partidas.exists?(@x.id)
    redirect_to mesa_partidas_path, alert: "No tienes acceso a esta partida."
  end

  def check_gestion
    return if puede_gestionar?
    redirect_to mesa_partida_path(@x), alert: "Solo el dueño de la partida puede gestionarla."
  end

  def puede_gestionar?
    @x.user == current_user || has_level?(:admin)
  end

  # Un master solo puede añadir grupos de los que es propietario; un admin, cualquiera
  def grupos_disponibles
    @grupos_disponibles ||= has_level?(:admin) ? Personajegroup.order(:nombre) : current_user.personajegroups.order(:nombre)
  end

  # Los grupos que el usuario no puede elegir (los añadió un admin) se conservan
  def asignar_grupos
    enviados = Array(params.dig(:mesa_partida, :personajegroup_ids)).reject(&:blank?).map(&:to_i)
    disponibles = grupos_disponibles.pluck(:id)
    @x.personajegroup_ids = (@x.personajegroup_ids - disponibles) + (enviados & disponibles)
  end
end
