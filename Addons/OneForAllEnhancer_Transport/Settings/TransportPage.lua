local _, enhancer = ...
local FLT = enhancer.OneForAll
local Settings = enhancer.Settings
if not (FLT and Settings) then return end
local UI, L, Q = FLT.UI, FLT.L, FLT.QoL

-- The "Transport (Enh.)" tab.
function Settings.pages.transport(page)
  page:heading("Transport")
  page:option("nearbyTransportTimers", "Nearby transport timers", "Use observed and shared timings in OneForAll's boat and zeppelin timer, and show tram countdowns and your arrival time while riding.")
  page:option("mapTransportTimers", "Transport timers on the world map", "Show countdowns beside boat, airship, and tram pins from Map Landmarks.")
  page:option("liftTimers", "Lift timers", "Show countdowns at supported lift landings after observing a lift in motion.")
  page:option("useLiveDockWatchTimings", "Use live DockWatch timings", "Use live estimates from DockWatch when that addon is installed and enabled.")
  page:option("provideDockWatchAPI", "Provide DockWatch-compatible API", "Let other addons read Enhancer timings through DockWatch's API when DockWatch is absent.")
  page:option("dockWatchPeerSync", "Share timings with DockWatch users", "Exchange transport sightings with DockWatch users in your guild, party, or raid.")
  page:option("discoverTransportPeers", "Discover transport peers", "Use the DockWatchData channel to find peers and exchange recent sightings by whisper.")
  page:option("shareTransportTimers", "Share transport timers", "Exchange recent route sightings with other Enhancer users in your guild, party, or raid.")
end
