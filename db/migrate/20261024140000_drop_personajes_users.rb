class DropPersonajesUsers < ActiveRecord::Migration[8.0]
  def change
    drop_table :personajes_users, id: false do |t|
      t.bigint :user_id, null: false
      t.bigint :personaje_id, null: false
    end
  end
end
