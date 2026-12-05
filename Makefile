.PHONY: backend-test backend-run dashboard-test dashboard-build seed compose-up

backend-test:
	cd backend && pytest -v

backend-run:
	cd backend && uvicorn app.main:app --reload --port 8000

dashboard-test:
	cd dashboard && npm test

dashboard-build:
	cd dashboard && npm run build

seed:
	python scripts/seed_dummy_data.py

compose-up:
	docker compose up --build
