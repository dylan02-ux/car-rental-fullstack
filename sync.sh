#!/bin/sh
# Brings the latest commits from the two project folders into this repo, then pushes.
# Work (and commit) in ../flutter_Car_Rental_project and ../car_rental_api as usual,
# then run:   ./sync.sh
set -e
cd "$(dirname "$0")"

git subtree pull --prefix=flutter_Car_Rental_project ../flutter_Car_Rental_project main -m "Sync Flutter app"
git subtree pull --prefix=car_rental_api ../car_rental_api main -m "Sync backend"
git push origin main
