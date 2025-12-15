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
    author = params[:author] || "名無し" # デフォルト値
    role = Comment.roles[:external]
    return render json: { error: "No text provided" }, status: 400 if text.blank?

    # コメントを保存
    comment = Comment.create!(content: text, author: author, role: role)

    # Jobに処理を移譲
    SpeakJob.perform_later(comment)

    render json: { status: "queued", message: "Speech processing started" }
  end
end
