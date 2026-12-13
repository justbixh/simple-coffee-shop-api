"""All configuration in one place. Values come from environment variables or a .env file."""
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env")

    # Defaults match docker-compose.yml, so the app runs even without a .env file.
    db_host: str = "127.0.0.1"
    db_port: int = 3306
    db_user: str = "coffee"
    db_password: str = "coffee"
    db_name: str = "coffee"
    db_pool_size: int = 5

    log_json: bool = False
    log_level: str = "INFO"


settings = Settings()
