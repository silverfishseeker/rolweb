class ChangeOroToDecimalInPersonajes < ActiveRecord::Migration[8.0]
  def change
    change_column :personajes, :oro, :decimal
  end
end
