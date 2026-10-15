class GeneralizeOrdenados < ActiveRecord::Migration[8.0]
  def change
    rename_table :pj_ordenados, :ordenados
    rename_index :ordenados, "index_pj_ordenados_on_ordenable", "index_ordenados_on_ordenable"

    remove_index :ordenados, [:ordenable_type, :ordenable_id, :list], unique: true, name: "index_pj_ordenados_on_ordenable_and_list"
    remove_index :ordenados, [:personaje_id, :list, :position], name: "index_pj_ordenados_on_personaje_list_position"
    remove_unique_constraint :ordenados, [:personaje_id, :list, :position], deferrable: :deferred, name: "uniq_pj_ordenados_personaje_list_position"

    rename_column :ordenados, :personaje_id, :entidad_id
    add_column :ordenados, :entidad_type, :string, default: "Personaje" # rellena las filas existentes
    change_column_default :ordenados, :entidad_type, from: "Personaje", to: nil

    add_unique_constraint :ordenados, [:entidad_type, :entidad_id, :list, :position], deferrable: :deferred, name: "uniq_ordenados_entidad_list_position"
  end
end
