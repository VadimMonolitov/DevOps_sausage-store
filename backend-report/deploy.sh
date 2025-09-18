docker build -t sausage-reporter .
docker run -d --name mongo -p 27017:27017 mongo
docker run --name sausage-reporter -ti -e PORT=8080 -e DB=${SPRING_DATA_MONGODB_URI} -p 8080:8080 sausage-reporter