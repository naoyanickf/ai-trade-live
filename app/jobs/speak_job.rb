require "openai"
require "fileutils"

class SpeakJob < ApplicationJob
  queue_as :default

  def perform(comment)
    text = comment.content
    return if text.blank?

    # OpenAI設定
    client = OpenAI::Client.new(access_token: ENV["OPENAI_API_KEY"])

    begin
      # TTS (Text to Speech) 実行
      response = client.audio.speech(
        parameters: {
          model: "tts-1",
          input: text,
          voice: "alloy" # alloy, echo, fable, onyx, nova, shimmer
        }
      )

      # 音声ファイルの保存先 (public/audios/)
      dir_path = Rails.public_path.join("audios")
      FileUtils.mkdir_p(dir_path)

      filename = "speech_#{Time.now.to_i}.mp3"
      file_path = dir_path.join(filename)

      File.open(file_path, "wb") do |file|
        file.write(response)
      end

      # ActionCableで配信画面に通知
      Rails.logger.info "Broadcasting to stream_channel: #{filename}, author: #{comment.author}"
      ActionCable.server.broadcast(
        "stream_channel",
        { audio_url: "/audios/#{filename}", text: text, author: comment.author }
      )
    rescue => e
      Rails.logger.error("SpeakJob Error: #{e.message}")
      # 必要であればリトライ処理などを記述
    end
  end
end
