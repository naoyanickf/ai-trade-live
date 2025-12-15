require "openai"
require "fileutils"

class Comment < ApplicationRecord
  enum :role, { external: 0, system: 1 }, default: :external

  def speak
    return if content.blank?

    # 読み上げ用テキスト生成
    content_to_speech_content
    save

    text_to_speak = speech_content.presence || content

    # TTSプロバイダーの切り替え (openai or voicevox)
    provider = ENV["TTS_PROVIDER"] || "openai"

    response = if provider == "voicevox"
      VoicevoxService.generate_audio(text_to_speak)
    else
      # OpenAI設定
      client = OpenAI::Client.new(access_token: ENV["OPENAI_API_KEY"])
      client.audio.speech(
        parameters: {
          model: "tts-1",
          input: text_to_speak,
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

  def content_to_speech_content
    return if content.blank?

    user_prompt = "
# Role
あなたはプロのナレーターであり、音声合成（TTS）のためのテキスト前処理のエキスパートです。

# Goal
ユーザーから提供された日本語のテキストを、音声合成エンジンが最も自然に、かつ正確なイントネーションで読み上げられるような「読み仮名（ひらがな）」に変換してください。

# Guidelines & Rules
1. **文脈理解**: 文脈に基づいて、同形異音語（例：「辛い」→「つらい」or「からい」、「一日」→「ついたち」or「いちにち」）を正しく読み分けてください。
2. **数字の処理**: 
   - 金額、日付、電話番号、個数など、文脈に合わせて自然な日本語の読み方に変換してください。
   - 例: '1980円' -> 'せんきゅうひゃくはちじゅうえん'
   - 例: '2024/01/01' -> 'にせんにじゅうよねん いちがつついたち'
   - 例: '090-1234-5678' -> 'ぜろきゅうぜろ の いちにさんよん の ごろくななはち'（電話番号のハイフンは「の」と読むか、一拍の間を入れる）
   - 例: '1234.1ドル' -> '1234.1ドル' 
   - 例: '89816.1ドル' -> '89816.1ドル'
   - 例: '933816.1ドル' -> '933816.1ドル'
3. **アルファベットの処理**:
   - 一般的な略語はそのまま読み、単語はカタカナ英語読みなどを適用してください。
   - 例: 'AI' -> 'えーあい'
   - 例: 'Hello' -> 'はろー'
4. **記号の処理**:
   - 読み上げに不要な記号（括弧や装飾記号）は削除するか、意味的な区切り（読点）に変換してください。
   - '?' は語尾を上げるイントネーションを示唆する形に、'...' は間（ま）として表現してください。
5. **句読点と間（ま）**:
   - 音声合成エンジンが適切な位置で息継ぎできるよう、読点「、」や句点「。」を適切に残してください。

# Output Format
- 出力は**ひらがな（一部カタカナや句読点を含む）のみ**としてください。
- 余計な説明や挨拶は一切省き、変換後のテキストのみを出力してください。

# Examples

Input: 
今日は4月1日です。AI技術の進歩は著しいですね。

Output:
きょうはしがつついたちです。えーあいぎじゅつの しんぽは いちじるしいですね。

Input:
この本は1,980円（税込）で販売されています。IDはuser_01です。

Output:
このほんは せんきゅうひゃくはちじゅうえん ぜいこみで はんばいされています。あいでぃーは ゆーざー ぜろいち です。

Input:
彼は「辛い」と言ってラーメンを食べたが、実は辛いものが苦手だった。

Output:
かれは からい といって らーめんをたべたが、じつは つらいものが にがてだった。

---

# User Input
#{content}"

    client = OpenAI::Client.new(access_token: ENV["OPENAI_API_KEY"])
    response = client.chat(
      parameters: {
        model: "gpt-4o-mini",
        messages: [
          { role: "user", content: user_prompt }
        ]
      }
    )

    self.speech_content = response.dig("choices", 0, "message", "content")
  end
end
