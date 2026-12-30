## what missing at this point
- I forgot to edit mines , sun or moon , roullete game to they also use single shared user inventory.

## some of future plans and steps I want to do 
- creating json style config for any small to big action in app and in game for logging and persistage to a database for building history  and top winner videocheck style game replay.
- reviewing games logic to creating real truth pro.. fair system that for now works on local but when project development gets done like user inventory and games logic process all should be edited to use backend server online data.
- adding flutter_scene to project for creating new or recreating some of current features using 3d model engine.
- full creating bugless handler and system for ton connect .
- full creating bugless handler for login by telegram bot widgets and maybe google .
- full creating bugless handler for sending stars payment invoices to telegram for handling and making sure even if app runs at any interface else then telegram webview this system still works by trying and if need requesting to launch telegram app and let telegram show invoices request .
-  using wizard reseller API for other then gift products inside giftshop(store part of project)
- creating real time gram rate updater (later this process happens server side) for exchange between gram and stars and gifts prices.
- many new Games (some of them is: a traid style game for trading crypto coin by crypto coin but all inputs and outputs converted to gram and this game also finally should be connected to backend.  Escape Game , Keno Game , Slot Games , few cool games in style of pianotails and doodle jump )
- creating tasks menu for that part user do a task and gets reward.
- upgrading app UI for more real natural style phone launcher screen(app_drawer) and tiny balance box with same style at any part of project to show real time user balance .
- creating user profile menu that contains some statics and cool informative metrics like games user played , when user joined , biggest multiplier , highest value win , intrested games by user history of all deposit and withdrawal , checking games fair menu with downloadable or exportable games and rounds config, some settings
- creating wallet and inventory page (or appItem) for showing things user owned and deposit and withdrawal menu .
- creating support menu for contacting with support for urgent scenario or problem or questions .
- deciding on keeping and working on internal chat with telegram style UI or removing that .
- creating leader and top daily , weekly, montly users page.
- creating Raffles and Giveway in two mode free and paid (created by users for users) page .
- creating full Admin control panel and manager that has access to monitor and create changes from each tiny color to how games served logic parametres , with support of creating tasks , query user and check all informations and history + adjust balances (in case of mistakes in deposit , withdrawal, game logic for refund or related scenario.), send notification to users screen , add rewards , getting logs and databases and review videocheck styles game replays , adjusting store stocks and products or partners wallets amount for reselling items,  in better word (a full CRM management panel)
- maybe few days resting after all of this done. 






## updates 
- gift shop / upgrade catalog loading fixed (`GiftItem.fromCatalogJson` for snake_case `telegram_gifts.json`)
- territory game: synced provably-fair seeds, 2-player countdown, fixed 16ms physics ticks, replay slice seeds (from tma_client)
- I fixed mines game too to it use user inventory
- basic of ball escape game added
- simple wallet balance viewer in main screen status bar added
- the problem with upgrade game and gift shop solved and they working correctly.
- Giftfall 6x5 scatter-pays / tumble slot added, with frozen gift-symbol config in `assets/giftfall/giftfall_symbols.json`.
