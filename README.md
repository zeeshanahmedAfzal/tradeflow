# TradeFlow

TradeFlow is a Flutter paper-trading app for the **021 Trading App Assignment**. It runs entirely on the device with simulated quotes and virtual money. A fresh account starts with **₹15,000**, an empty Favorites watchlist, and no holdings or orders.

## Run locally

Use Flutter stable with Dart 3.6 or newer. From the repository root, run:

```sh
flutter pub get
flutter run
```

To choose Chrome explicitly, run `flutter run -d chrome`. For another target, list the available devices with `flutter devices` and pass a device ID with `-d`. The app needs no API keys, backend, or `.env` file.

## Assignment features

| Feature | What to try |
| --- | --- |
| Watchlist | Create, rename, and delete lists. Add symbols from the picker, drag them to reorder, and remove them. A stock can appear in multiple lists with the same live price. Tap its row to open a prefilled trade ticket. |
| Live Prices | In Markets, search or scroll through all ten stocks. Each row shows the last traded price (LTP), change in rupees and percent, and a brief green or red price-text flash on a tick. |
| Buy/Sell Ticket | Choose Buy or Sell and enter a positive whole-share quantity. Watch the LTP and estimate update. Submission rechecks the latest price, wallet balance for Buy, and owned shares for Sell. The confirmation shows the executed price, quantity, total, and updated wallet balance. |
| Holdings | In Portfolio, see quantity, average cost, live LTP, current value, and unrealized P&L in rupees and percent. Sort by P&L (default, descending), symbol, or current value. Tap a row to trade. A full sale removes the holding. |

Order History shows executed fills and realized P&L for Today or a custom date range. The Live P&L badge shows unrealized P&L for open holdings.

**Supported stocks:** RELIANCE, TCS, INFY, HDFCBANK, ICICIBANK, SBIN, ITC, LT, BHARTIARTL, and AXISBANK.

## Quick walkthrough

1. Open **Markets** and watch the quotes change. In **Watchlist**, create a list and add TCS and ITC. Drag one above the other.
2. Tap **TCS**, buy two shares, and check the fill and remaining wallet balance on the confirmation screen.
3. Open **Portfolio** to see the holding and its live P&L. Try selling three shares to see the quantity check, then sell one and confirm that one remains.
4. Open **Orders** to review the fills. Relaunch the app from the same installation or browser origin and profile to verify that the watchlist, wallet, remaining holding, and orders are restored.

See [WALKTHROUGH.md](WALKTHROUGH.md) for the recording outline.

## Stress mode and tests

The mock feed uses one-second intervals by default. Stress mode switches to 200 ms, or approximately 50 ticks per second across all ten stocks.

```sh
flutter run -d chrome --dart-define=TRADEFLOW_MARKET_STRESS=true
```

Run the automated checks from the repository root:

```sh
flutter analyze
flutter test
flutter test --dart-define=TRADEFLOW_MARKET_STRESS=true
```

The suite covers tick cadence and row isolation, watchlist operations, inline order validation, exact execution amounts, portfolio sorting and totals, and reopening Hive storage. To check scrolling and frame smoothness on a target device, run stress mode and scroll Markets and Portfolio while the prices update. A ten-holding run needs more virtual cash than the default ₹15,000 wallet.

## How it works

- **Market data:** A single mock feed publishes bounded quotes. Each stock row listens to its own symbol. Quotes reset to synthetic reference prices at startup.
- **Execution:** The order service reads the latest LTP on submission and uses integer paise for money. The repository saves the wallet, holdings, and order history as one Hive snapshot before acknowledging the fill.
- **Persistence:** Watchlists, membership, order within each list, and active selection are stored separately in Hive. For a repeatable browser restart test, run `flutter run -d web-server --web-port 8080` and open `http://localhost:8080` in the same browser profile each time.

The app uses Flutter and Dart, GetX for reactive state and routing, and Hive for local storage.

```text
lib/
  app/          App shell, bindings, routes, and shared theme
  core/         Market feed, storage, trading state, and shared widgets
  features/     Markets, Watchlist, Trade, Portfolio, and Orders
test/
  core/         Market feed and order execution tests
  features/     Feature-specific calculation and widget tests
  support/      In-memory test storage
  app_stress_workflow_test.dart
```
