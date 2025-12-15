class AddSpeechContentToComments < ActiveRecord::Migration[8.1]
  def change
    add_column :comments, :speech_content, :text
  end
end
