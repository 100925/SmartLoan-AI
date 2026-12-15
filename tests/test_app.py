import pytest
from fastapi.testclient import TestClient
from app import app
from model import emi

SAMPLE = dict(monthly_income=60000, monthly_expenses=20000, existing_emi=5000, loan_amount=400000, tenure_months=36, annual_rate=11)


@pytest.fixture(scope='module')
def client():
    with TestClient(app) as c:
        yield c


def test_home(client):
    assert 'SmartLoan AI' in client.get('/').text
    assert client.get('/static/app.js').status_code == 200


def test_health(client):
    assert client.get('/api/health').json() == {'status': 'ok'}


def test_prediction(client):
    response = client.post('/api/predict', json=SAMPLE)
    assert response.status_code == 200
    result = response.json()
    assert 0 <= result['demo_score'] <= 100
    assert result['monthly_emi'] == round(emi(400000,11,36),2)
    assert result['remaining_monthly'] == pytest.approx(35000-result['monthly_emi'],abs=.01)
    assert 'Educational' in result['notice']


@pytest.mark.parametrize('changes',[{'monthly_income':0},{'annual_rate':-1},{'tenure_months':0},{'tenure_months':1.5},{'loan_amount':-1},{'extra':'x'}])
def test_invalid_inputs(client,changes):
    assert client.post('/api/predict',json={**SAMPLE,**changes}).status_code == 422


def test_zero_interest(client):
    assert emi(120000,0,12)==10000
    result=client.post('/api/predict',json={**SAMPLE,'annual_rate':0}).json()
    assert result['total_interest']==0


def test_metrics(client):
    metrics=client.get('/api/metrics').json()
    assert metrics['records']==2400 and metrics['synthetic']
    assert metrics['train_records']+metrics['test_records']==2400
    assert len(metrics['metrics'])==2
    for m in metrics['metrics']:
        assert sum(map(sum,m['confusion_matrix']))==metrics['test_records']
        assert 0 <= m['accuracy'] <= 1
