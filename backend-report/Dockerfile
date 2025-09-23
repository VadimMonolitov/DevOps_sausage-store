FROM python:latest
RUN apt-get update && apt-get install -y ca-certificates wget
RUN wget -O /usr/local/share/ca-certificates/YandexCA.crt https://storage.yandexcloud.net/cloud-certs/CA.pem
RUN update-ca-certificates
ADD app.py /app/
WORKDIR /app
COPY requirements.txt ./
RUN pip install -r requirements.txt
ENTRYPOINT ["python"]
CMD ["app.py"]
EXPOSE 8080