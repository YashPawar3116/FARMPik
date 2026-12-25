# Integrated FARMPik architecture

Flutter shell (original art, screens and routing)
  ├── Native Market Comparison + Route Maps → /api/v1/markets/* (original ProfitLoss)
  ├── Original Supply Chain grid → service targets
  ├── Native transport planner (local preview, explicitly labelled)
  └── Right-hand Sakhi launcher → Android platform WebView (trusted HTTPS origin)
       ├── Profile and marketplace, lots, buyer demands, offers
       ├── Schemes and GP weather archive / Open-Meteo live weather
       ├── Market trend and live news
       └── Animated Sakhi, speech recognition, deterministic lot wizard
                 → /api/assistant, /api/assistant/voice, /api/news
                 → Separate confirm steps for draft and publication

One FastAPI backend on Render, one PostgreSQL database (SQLite for local testing).
Original market engine remains accessible through a compatibility APIRouter. The
unified service layer is hosted on the same server as the API. Android WebView
persistent local storage shares the user's session between service pages; all
mutations are authenticated and server-authorized. API provider credentials are
server-only. Android WebView refuses untrusted origins, mixed content and SSL errors;
explicit external news links open outside the trusted workspace.
