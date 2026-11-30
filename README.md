[This README is also available in Spanish](README_es.md).

# Varacia

A Ruby on Rails web app for managing the content of Varacia, a homebrew tabletop role-playing system.

**Live demo:** [rol.varacia.work.gd](https://rol.varacia.work.gd)

![Public character listing](docs/screenshots/personajes-publicos.png)

## Features

- **Character sheets** — classes, abilities, stats, body parts/health, status effects, inventory and equipped items, all editable live from the sheet (autosaved via Turbo Streams).
- **Encyclopedia** — items, classes, abilities, mobs, spells, and rituals, organized by category, with a client-side live search on the listing pages.
- **Gallery** — character art and illustrations, filterable by tag.
- **Lore/stories** section for worldbuilding content.
- **Admin tooling** — an in-app admin panel, database/image backup & restore, and cache management, gated behind a role-based access system (superadmin/admin/game master/player/unlogged).
- Spanish-only UI (`config.i18n.default_locale = :es`, and almost all app copy is hardcoded Spanish in the views rather than pulled through `I18n.t`); Rails' i18n framework is wired up but effectively only covers Devise's own strings, not this app's content.
- **Devise-based authentication** with per-character ownership and per-group (game table) permissions.

## Tech stack

- Ruby 3.4.7 / Rails 8.0.3
- PostgreSQL 16
- Hotwire (Turbo) + importmap, with vanilla JS for the interactive bits (the `stimulus-rails` gem is installed but not actually used beyond a placeholder controller)
- Puma
- Devise (authentication) + Kaminari (pagination)
- MiniMagick / image_processing (image variants) + SassC (stylesheets)
- HTTParty + Mailgun (transactional email)
- Minitar (backup/restore)
- Docker & Docker Compose (development and production images share the same codebase, configured entirely through environment variables)

## Architecture highlights

- **Swappable image storage** — `app/uploaders/` defines a common uploader interface with three interchangeable backends (local disk, database, S3-compatible), selected at runtime via `IMAGE_STORAGE_BACKEND`. In development this targets a local MinIO container; in production, Cloudflare R2.
- **Pluggable caching layer** — `app/lib/` implements a custom cache interface with `memory`, `disk`, `hybrid`, `unlimited`, and `none` backends, so caching strategy can be tuned per environment without touching application code.
- **Typed, validated environment configuration** — `config/env_vars.rb` centralizes every environment variable with its type, default value, and (where relevant) allowed values, and fails fast at boot if a variable required in production is missing.

## Deployment

In production this app runs split across managed services, all pointed at by the same Docker image via environment variables: [Render](https://render.com) (web), [Aiven](https://aiven.io) (PostgreSQL), [Cloudflare R2](https://developers.cloudflare.com/r2/) (images), and [Mailgun](https://www.mailgun.com) (email).

## Installation

This application can be run either as Docker containers (development mode) or as a normal Ruby on Rails application (production mode). To test it, Docker is recommended, where everything is already configured and it is the most convenient option.

### Development mode
To run it in *Docker*, follow these steps:

1. Install Docker (duh).

2. Run `docker compose up` in the root folder.

3. You can access the web interface at localhost:80. You may access the database on port 5555.

There is an admin system within the webpage for changing the data. You must set `admin_password` in rail's credentials to be able to access it, and then navigate to `/adminsession/new`.

### Docker Production mode
You can run this app as it is in production mode just by using `docker-compose.production.yml` insted of `docker-compose.yml`. For that you cun run `docker compose -f docker-compose.production.yml up`. Remember to add `--build` if you change from one mode to the other to properly rebuild the corresponding web server image. 

### Actual Production mode
To run this application correctly in your custom environment it is required you configure it properly via environment variables. You must check **VARS** and **PRODUCTION_REQUIRED_VARS** in *app/lib/env_vars*. Dotenv is used so you can configure them in `.env`.
