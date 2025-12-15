require "openai"
require "fileutils"

class Comment < ApplicationRecord
  enum :role, { external: 0, system: 1 }, default: :external

  def speak
    return if content.blank?

    # TTSプロバイダーの切り替え (openai or voicevox)
    provider = ENV["TTS_PROVIDER"] || "openai"

    response = if provider == "voicevox"
      VoicevoxService.generate_audio(content)
    else
      # OpenAI設定
      client = OpenAI::Client.new(access_token: ENV["OPENAI_API_KEY"])
      client.audio.speech(
        parameters: {
          model: "tts-1",
          input: content,
          voice: "alloy"
        }
      )
    end

    return unless response # 失敗時は中断

    # 音声ファイルの保存先 (public/audios/)
    dir_path = Rails.public_path.join("audios")
    FileUtils.mkdir_p(dir_path)

    filename = "speech_#{Time.now.to_i}.mp3"
    file_path = dir_path.join(filename)

    File.open(file_path, "wb") do |file|
      file.write(response)
    end

    # ActionCableで配信画面に通知
    Rails.logger.info "Broadcasting to stream_channel: #{filename}, author: #{author}"
    ActionCable.server.broadcast(
      "stream_channel",
      { audio_url: "/audios/#{filename}", text: content, author: author }
    )
  end
end
