from contextlib import asynccontextmanager
from pathlib import Path
from fastapi import FastAPI, HTTPException
from fastapi.responses import FileResponse
from fastapi.staticfiles import StaticFiles
from pydantic import BaseModel, Field, ConfigDict
from model import train, predict
from repayment import Scenario, compare

ROOT = Path(__file__).resolve().parent


@asynccontextmanager
async def lifespan(app):
    app.state.model, app.state.metrics = train()
    yield


app = FastAPI(title='SmartLoan AI – educational demo', version='1.0.0', lifespan=lifespan)
app.mount('/static', StaticFiles(directory=ROOT / 'static'), name='static')


class LoanInput(BaseModel):
    model_config = ConfigDict(extra='forbid', allow_inf_nan=False)
    monthly_income: float = Field(ge=1, le=100000000)
    monthly_expenses: float = Field(ge=0, le=100000000)
    existing_emi: float = Field(ge=0, le=100000000)
    loan_amount: float = Field(ge=1, le=100000000)
    tenure_months: int = Field(ge=1, le=360)
    annual_rate: float = Field(ge=0, le=60)


@app.get('/', include_in_schema=False)
def home():
    return FileResponse(ROOT / 'static' / 'index.html')


@app.get('/api/health')
def health():
    return {'status': 'ok'}


@app.get('/api/metrics')
def metrics():
    return app.state.metrics


@app.post('/api/predict')
def prediction(data: LoanInput):
    return predict(app.state.model, data.model_dump())


@app.post("/api/repayment")
def repayment(data: Scenario):
    if data.lump_sum and data.lump_month > data.tenure_months:
        raise HTTPException(422, "One-time payment exceeds the loan term")
    return compare(data)


if __name__ == '__main__':
    import uvicorn
    uvicorn.run(app, host='127.0.0.1', port=8000)
