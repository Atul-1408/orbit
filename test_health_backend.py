import requests

BASE_URL = "http://127.0.0.1:8001"

def test_health_workflow():
    print("Testing Health Backend...")

    # 1. Get Today's Vitals (Should create default)
    print("\n1. GET /health/today")
    try:
        response = requests.get(f"{BASE_URL}/health/today")
        response.raise_for_status()
        data = response.json()
        print(f"Response: {data}")
        assert data["sleep_hours"] == 0.0
        assert data["water_glasses"] == 0
        assert data["steps"] == 0
        print("✅ Default vitals created successfully")
    except Exception as e:
        print(f"❌ Failed to get vitals: {e}")
        return

    # 2. Update Vitals (Partial)
    print("\n2. PATCH /health/today (Partial Update)")
    try:
        payload = {"sleep_hours": 6.5, "steps": 5000}
        response = requests.patch(f"{BASE_URL}/health/today", json=payload)
        response.raise_for_status()
        data = response.json()
        print(f"Response: {data}")
        assert data["sleep_hours"] == 6.5
        assert data["steps"] == 5000
        assert data["water_glasses"] == 0 # unchanged
        print("✅ Partial update successful")
    except Exception as e:
        print(f"❌ Failed to update vitals: {e}")

    # 3. Update to Trigger Growth Bonus
    print("\n3. PATCH /health/today (Trigger Bonus)")
    try:
        # Sleep > 7, Water >= 8, Steps > 8000
        payload = {"sleep_hours": 7.5, "water_glasses": 8, "steps": 8500}
        response = requests.patch(f"{BASE_URL}/health/today", json=payload)
        response.raise_for_status()
        data = response.json()
        print(f"Response: {data}")
        assert data["growth_bonus"] == True
        print("✅ Growth bonus triggered")
    except Exception as e:
        print(f"❌ Failed to trigger bonus: {e}")

if __name__ == "__main__":
    test_health_workflow()
