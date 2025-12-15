class SpeakJob < ApplicationJob
  queue_as :default

  def perform(comment)
    comment.speak
  rescue => e
    Rails.logger.error("SpeakJob Error: #{e.message}")
  end
end
