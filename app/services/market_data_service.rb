require "net/http"
require "json"
require "uri"

class MarketDataService
  def self.fetch_btc_data
    # Binance APIから BTC/USDT の5分足を5本取得
    uri = URI("https://api.binance.com/api/v3/klines?symbol=BTCUSDT&interval=5m&limit=5")

    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = true
    # 開発環境でのSSLエラー回避のため、一時的に検証を無効化
    http.verify_mode = OpenSSL::SSL::VERIFY_NONE

    request = Net::HTTP::Get.new(uri)
    response = http.request(request)

    klines = JSON.parse(response.body)

    # データ整形
    # klines format: [open_time, open, high, low, close, volume, ...]
    latest = klines.last
    previous = klines[-2]

    current_price = latest[4].to_f
    open_price = latest[1].to_f
    price_change = current_price - open_price
    trend = price_change > 0 ? "上昇" : "下落"

    {
      price: current_price,
      trend: trend,
      change: price_change.round(2),
      chart_data: klines.map { |k| { time: Time.at(k[0]/1000), open: k[1], close: k[4] } }
    }
  rescue => e
    Rails.logger.error "MarketDataService Error: #{e.message}"
    nil
  end
end
