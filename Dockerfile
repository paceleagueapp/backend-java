FROM eclipse-temurin:21.0.13.1_2-jdk AS builder

WORKDIR /app

COPY api/gradlew .
COPY api/gradle ./gradle
COPY api/build.gradle .
COPY api/settings.gradle .
COPY api/src ./src

RUN chmod +x ./gradlew
RUN ./gradlew clean bootJar -x test

# 21.0.13.1+ 고정: CVE-2026-114938(Java4Shell, Base64 디코더 AVX-512 인트린식 힙 오버플로) 수정판.
# 플로팅 태그(21-jre)는 캐시/빌드 시점에 따라 취약 버전이 들어올 수 있어 패치 버전을 명시한다.
FROM eclipse-temurin:21.0.13.1_2-jre

WORKDIR /app

RUN groupadd -r app && useradd -r -g app app

COPY --from=builder --chown=app:app /app/build/libs/*.jar app.jar

# 정적 사이트(web/)는 이 앱이 서빙하지 않고, EC2의 Nginx가 /var/www/paceleague에서 직접 서빙한다.
# 배포 스크립트(.github/ssm-commands.json)가 이 이미지에서 /web-dist를 꺼내
# /var/www/paceleague로 동기화하는 방식으로 api/web을 한 번의 배포로 함께 갱신한다.
COPY web /web-dist

USER app

ENTRYPOINT ["java", "-jar", "app.jar"]