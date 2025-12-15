require "net/http"
require "uri"
require "json"

class VoicevoxService
  BASE_URL = "http://localhost:50021"
  SPEAKER_ID = 3 # ずんだもん(ノーマル)

  def self.generate_audio(text)
    # 1. 音声合成用クエリの作成
    query_uri = URI("#{BASE_URL}/audio_query")
    query_uri.query = URI.encode_www_form({ text: text, speaker: SPEAKER_ID })

    query_response = Net::HTTP.post(query_uri, "")
    unless query_response.is_a?(Net::HTTPSuccess)
      Rails.logger.error "VOICEVOX audio_query failed: #{query_response.body}"
      return nil
    end

    query_data = JSON.parse(query_response.body)
    query_data["speedScale"] = 1.2 # 少し早くする

    # 2. 音声合成の実行
    synthesis_uri = URI("#{BASE_URL}/synthesis")
    synthesis_uri.query = URI.encode_www_form({ speaker: SPEAKER_ID })

    http = Net::HTTP.new(synthesis_uri.host, synthesis_uri.port)
    request = Net::HTTP::Post.new(synthesis_uri.request_uri)
    request["Content-Type"] = "application/json"
    request.body = query_data.to_json

    response = http.request(request)

    if response.is_a?(Net::HTTPSuccess)
      response.body # バイナリデータ
    else
      Rails.logger.error "VOICEVOX synthesis failed: #{response.body}"
      nil
    end
  rescue => e
    Rails.logger.error "VoicevoxService Error: #{e.message}"
    nil
  end
end
