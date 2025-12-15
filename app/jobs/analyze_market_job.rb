class AnalyzeMarketJob < ApplicationJob
  queue_as :default

  def perform
    # 市場分析と発話を実行
    AiDirectorService.analyze_and_speak
  end
end
