#!/bin/sh
# Notify Naver of every URL in sitemap.xml. Run after a deploy is live:  sh _build/indexnow.sh
# The key is public by design (it must be served at the site root).
K=52182ddb146a9399604da275bd0c516b
H=tutorlove.co.kr
URLS=$(curl -s "https://$H/sitemap.xml" | grep -o '<loc>[^<]*' | sed 's/<loc>\(.*\)/"\1"/' | paste -sd, -)
printf '{"host":"%s","key":"%s","keyLocation":"https://%s/%s.txt","urlList":[%s]}' "$H" "$K" "$H" "$K" "$URLS" |
  curl -s -w '\nHTTP %{http_code}\n' -H 'Content-Type: application/json; charset=utf-8' --data-binary @- https://searchadvisor.naver.com/indexnow
