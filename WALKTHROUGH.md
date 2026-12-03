# TradeFlow walkthrough

**Target length: about 2 minutes 35 seconds.**

Before recording, start in Markets with enough virtual cash for two TCS shares. A fresh local app session with no saved data starts at ₹15,000. Keep the app visible and let a price update or a confirmation finish before moving on.

| Time | Show | Suggested narration |
| --- | --- | --- |
| 0:00–0:18 | Open **Markets**, pause on the price list, and point out the virtual wallet. | “This is TradeFlow, a Flutter stock trading simulator. The app updates simulated prices live, and the wallet uses virtual money.” |
| 0:18–0:32 | Search for **TCS**, then clear the search. | “I can search by symbol or company name and see the current simulated quote.” |
| 0:32–0:55 | Open **Watchlist**, create **Demo**, add **TCS**, and switch away and back. | “I can keep multiple watchlists. The same price feed updates the stock here and in Markets.” |
| 0:55–1:23 | Tap **TCS**, choose **Buy**, and set quantity to **2**. Submit and pause on the confirmation. | “The ticket updates the estimate as the price moves. The confirmation shows the executed price, total, and remaining wallet balance.” |
| 1:23–1:44 | Return to Markets from the confirmation, switch to **Portfolio**, and show quantity, invested amount, allocation, and P&L. | “Portfolio now shows the two shares and their unrealized gain or loss at the current price.” |
| 1:44–2:06 | Tap the holding, select **Sell**, leave quantity at **1**, and submit. | “I own two shares, so I can sell one and keep the other. The sell proceeds go back to the virtual wallet.” |
| 2:06–2:25 | From the confirmation, tap **View Orders**. Show both orders and briefly switch filters. | “Order History shows the sell and buy with the executed prices and quantities.” |
| 2:25–2:35 | Optional cut to a separate stress-mode run on Markets. | “Stress mode makes the same mock feed update about five times per second per stock.” |

For the optional clip, prelaunch or restart with this command so the recording skips startup time.

```sh
flutter run -d chrome --dart-define=TRADEFLOW_MARKET_STRESS=true
```
