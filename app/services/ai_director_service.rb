class AiDirectorService
  CHARACTER_NAME = "AIずんだもん"
  def self.analyze_and_speak
    # 1. 市場データの取得
    data = MarketDataService.fetch_btc_data
    return unless data

    # 2. プロンプトの構築
    prompt = <<~TEXT
      あなたは「AI VTuber」として振る舞ってください。
      現在、ライブ配信中でビットコインのチャートを見ながら雑談しています。
      以下の相場データを元に、リスナーに向けて短くリアクションや実況をしてください。

      【現在の状況】
      - 現在価格: #{data[:price]} USDT
      - 直近5分の動き: #{data[:trend]} (変化幅: #{data[:change]})

      【設定】
      - 「ずんだもん」になりきって発言してください。
      - 自然な形で、語尾を「のだ」を適切に使用してください。

      【指示】
      - 価格が上がっていれば喜んだり興奮してください。
      - 下がっていれば不安がったり、悲鳴を上げたりしてください。
      - 専門用語（「ガラった」「リバった」「ヨコヨコ」など）を軽く交えるとそれっぽいです。
      - 1-2文程度の短い話し言葉で出力してください。
      - 「AI VTuber:」などの接頭辞は不要です。セリフのみを出力してください。
      - 価格を表現するときは、必ず「ドル」をつけてください。
    TEXT

    # 3. OpenAI Chat Completion API 呼び出し
    client = OpenAI::Client.new(access_token: ENV["OPENAI_API_KEY"])
    response = client.chat(
      parameters: {
        model: "gpt-4o", # または gpt-3.5-turbo
        messages: [ { role: "user", content: prompt } ]
      }
    )

    ai_comment = response.dig("choices", 0, "message", "content")&.strip

    # 4. 発言（Comment保存 -> TTS & Broadcast）
    if ai_comment.present?
      # role: :system で保存してシステム発言として扱う
      comment = Comment.create!(content: ai_comment, author: CHARACTER_NAME, role: :system)
      # モデルの after_create や controller のロジックに任せるか、ここで明示的に speak を呼ぶ
      # ここでは Comment モデルの save 後のフックがない前提で、手動で speak を呼びます（モデルに speak メソッドを実装済み）
      SpeakJob.perform_later(comment)
    end
  end
end
