FROM python:latest
RUN apt-get update && apt-get install -y ca-certificates
ADD https://storage.yandexcloud.net/cloud-certs/CA.pem /usr/local/share/ca-certificates/YandexCA.crt
RUN update-ca-certificates
ADD app.py /app/
WORKDIR /app
COPY requirements.txt ./
RUN pip install -r requirements.txt
ENTRYPOINT ["python"]
CMD ["app.py"]
EXPOSE 8080