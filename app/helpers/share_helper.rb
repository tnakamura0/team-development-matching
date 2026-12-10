module ShareHelper
  def x_share_url(text:, url:, hashtags: [])
    params = {
      text: text,
      url: url,
      hashtags: hashtags.join(",")
    }

    "https://x.com/intent/tweet?#{params.to_query}"
  end
end
