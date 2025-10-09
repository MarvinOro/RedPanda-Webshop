RedPanda-Webshop — README

This README summarizes the project, the technologies used, how the app is structured and run, and the git debugging / secret-removal workflow performed at the end of development (detailed steps and commands included). It also lists recommended best practices to avoid leaking secrets in the future.

---

Project overview
RedPanda-Webshop is an Angular single-page application (SPA) with a minimal Express server to create Stripe Checkout sessions. The frontend displays products, a cart, and performs client-side checkout via Stripe. The small server accepts cart data, creates a Stripe Checkout session, and returns the session id for the frontend to redirect the user.

High-level features:
- Product listing, filters and product box components
- Cart management (add/remove/quantity) with a shared `CartService`
- Checkout via Stripe Checkout (publishable key on the client, secret key on the server)
- Minimal Node/Express server for server-side Stripe calls

---

Tech stack and tools used
- Frontend
  - Angular (TypeScript)
  - RxJS (BehaviorSubject used for cart state)
  - Angular Material (UI components)
  - Tailwind CSS (utility styles)
  - Google Fonts & Material Icons
  - Stripe client: @stripe/stripe-js (loadStripe + redirectToCheckout)
- Backend
  - Node.js + Express (server/server.js)
  - Stripe server SDK (server uses process.env.STRIPE_SECRET)
  - dotenv (for local development environment variables)
- Development tooling
  - npm / package.json scripts
  - Angular CLI (ng serve, build)
  - PostCSS / Tailwind / other build tools (project config)
- Git / security / maintenance
  - Interactive rebase (git rebase -i) and git commit --amend
  - git bundle for safe offline backups
  - git log -S, git grep, git rev-list for searching history/blobs
  - git filter-repo or BFG (recommended) for full-history scrubs
  - --force-with-lease for safe force-pushes
  - Pre-commit recommendations: git-secrets, pre-commit hooks

---

Repository structure (important files)
- src/ — Angular app
  - src/app/ — components, services, pages
    - pages/cart/cart.component.ts — cart UI + checkout flow (calls loadStripe(...))
    - pages/home/ — product listing, product-box components
    - services/cart.service.ts — cart BehaviorSubject, addToCart, etc.
  - src/environments/environment.ts / environment.prod.ts — app-level config (store publishable key here)
- server/ — Express server
  - server.js — creates Stripe Checkout sessions using process.env.STRIPE_SECRET
- tools/ — helper scripts (e.g., tools/remove-secret-rebase.ps1)
- .env (ignored) — local environment variables (STRIPE_SECRET) — do NOT commit
- .env.example — placeholder keys for developers
- .gitignore — excludes .env, node_modules, and build artifacts

---

Running the app (local development)
1. Install dependencies
   npm install
   cd server
   npm install
   cd ..

2. Add local environment file (server secret)
   Create a file at the repo root (or server/.env) with:
   STRIPE_SECRET=sk_test_YOUR_SECRET_KEY
   Ensure .gitignore contains /.env (so you do not commit it).

3. Start the backend server
   node server/server.js

4. Start the Angular frontend
   ng serve

5. Open the app
   By default the app will be available at http://localhost:4200 and the server at http://localhost:4242