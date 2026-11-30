class CreateMesaPartidas < ActiveRecord::Migration[8.0]
  def change
    create_table :mesa_partidas do |t|
      t.string :nombre
      t.bigint :user_id
      t.timestamps
      t.index :user_id
    end

    create_table :mesa_partidas_personajegroups, id: false do |t|
      t.bigint :partida_id
      t.bigint :personajegroup_id
      t.index :partida_id
      t.index :personajegroup_id
    end
  end
end
