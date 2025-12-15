require "openai"
require "fileutils"

class StreamController < ApplicationController
  # APIとして叩くため、CSRF対策を無効化（必要に応じて認証を入れてください）
  skip_before_action :verify_authenticity_token, only: [ :speak ]

  def index
    # 配信画面の表示
  end

  def speak
    text = params[:text]
    return render json: { error: "No text provided" }, status: 400 if text.blank?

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
      Rails.logger.info "Broadcasting to stream_channel: #{filename}"
      ActionCable.server.broadcast(
        "stream_channel",
        { audio_url: "/audios/#{filename}", text: text }
      )

      render json: { status: "success", file: filename }
    rescue => e
      render json: { error: e.message }, status: 500
    end
  end
end
