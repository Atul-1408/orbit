from textblob import TextBlob


def analyze_sentiment(text: str) -> float:
    """Return sentiment polarity in range [-1.0, 1.0]."""
    polarity = float(TextBlob(text).sentiment.polarity)
    if polarity < -1.0:
        return -1.0
    if polarity > 1.0:
        return 1.0
    return polarity
