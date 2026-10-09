# 승인 사용자(PayUser)는 주문 생성 후 바로 결제 승인을 반복하고, 구경꾼(Bystander)은 결제와 무관한 주문 목록 조회만 한다.
# 가짜 PG 가 승인마다 2초 늦게 답하는 동안 구경꾼 요청이 DB 연결을 얻는지 본다.
import itertools, json, os, random, threading
from locust import HttpUser, task, constant, between
ADDR = json.load(open(os.environ["ADDR_FILE"]))       # email -> address_id
OPTIONS = json.load(open(os.environ["OPTION_FILE"]))  # option ids
_pay = itertools.count(1); _by = itertools.count(301); _lock = threading.Lock()
def login(client, email):
    r = client.post("/api/v1/users/login", json={"email": email, "password": "Test1234!"}, name="login")
    r.raise_for_status()
class PayUser(HttpUser):
    weight = 4; wait_time = constant(0)
    def on_start(self):
        with _lock: n = next(_pay)
        self.email = f"pg_buyer_{n}@perf.test"; login(self.client, self.email)
    @task
    def order_and_pay(self):
        r = self.client.post("/api/v1/orders/orders", name="주문 생성",
                             json={"addressId": ADDR[self.email], "details": [{"productOptionId": random.choice(OPTIONS), "quantity": 1}]})
        if r.status_code != 201 and r.status_code != 200: return
        d = r.json()
        self.client.get("/api/v1/payments/success", name="결제 승인",
                        params={"paymentKey": "pk_" + d["pgOrderId"], "orderId": d["pgOrderId"], "amount": d["finalAmount"]})
class Bystander(HttpUser):
    weight = 1; wait_time = between(0.5, 1.0)
    def on_start(self):
        with _lock: n = next(_by)
        login(self.client, f"pg_buyer_{n}@perf.test")
    @task
    def my_orders(self):
        self.client.get("/api/v1/orders/orders", name="주문 목록 조회(결제와 무관)")
