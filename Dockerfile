# syntax=docker/dockerfile:1

# ============ Стадия 1: builder — собираем зависимости ============
FROM python:3.12-slim AS builder

WORKDIR /app

# Изолированное venv: его целиком перенесём в финальный образ.
RUN python -m venv /opt/venv
ENV PATH="/opt/venv/bin:$PATH"

# Сначала копируем только то, что нужно для установки зависимостей.
# Docker кэширует этот слой и не пересобирает, пока не менялся pyproject.toml / src.
COPY pyproject.toml ./
COPY src ./src
RUN pip install --no-cache-dir .

# ============ Стадия 2: test — ТОЛЬКО для CI ============
# Наследуемся от builder, чтобы зависимости были ровно те же, что в проде.
FROM builder AS test
RUN pip install --no-cache-dir ".[test]"
COPY tests ./tests
# По умолчанию этот образ запускает тесты.
CMD ["pytest", "tests", "-v"]

# ============ Стадия 3: runtime — финальный образ, его деплоим ============
FROM python:3.12-slim AS runtime

WORKDIR /app

# Забираем ТОЛЬКО готовое окружение. Компиляторы, pip-кэш, тесты сюда не попадают.
COPY --from=builder /opt/venv /opt/venv
COPY src ./src

ENV PATH="/opt/venv/bin:$PATH"
ENV APP_PORT=8040

EXPOSE 8040

# sh -c нужен, чтобы переменная ${APP_PORT} подставилась в команду.
CMD ["sh", "-c", "uvicorn src.main:app --host 0.0.0.0 --port ${APP_PORT}"]
