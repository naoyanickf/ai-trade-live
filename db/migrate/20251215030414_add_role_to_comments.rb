class AddRoleToComments < ActiveRecord::Migration[8.1]
  def change
    add_column :comments, :role, :integer, default: 0, null: false
  end
end
