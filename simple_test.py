import requests
import json

BASE_URL = "http://127.0.0.1:8000"

print("=" * 60)
print("Simple Auth Test")
print("=" * 60)

# Test registration
print("\n1. Testing Registration...")
try:
    response = requests.post(
        f"{BASE_URL}/auth/register",
        json={"username": "testuser", "password": "test123"}
    )
    print(f"   Status Code: {response.status_code}")
    
    if response.status_code == 201:
        print(f"   ✅ Success! Response: {response.json()}")
    else:
        print(f"   ❌ Error: {response.status_code}")
        print(f"   Response Text: {response.text}")
        
except Exception as e:
    print(f"   ❌ Exception: {e}")

# Test login
print("\n2. Testing Login...")
try:
    response = requests.post(
        f"{BASE_URL}/auth/login",
        data={"username": "testuser", "password": "test123"}
    )
    print(f"   Status Code: {response.status_code}")
    
    if response.status_code == 200:
        tokens = response.json()
        print(f"   ✅ Success! Got tokens")
        print(f"   Access Token (first 50 chars): {tokens['access_token'][:50]}...")
    else:
        print(f"   ❌ Error: {response.status_code}")
        print(f"   Response Text: {response.text}")
        
except Exception as e:
    print(f"   ❌ Exception: {e}")

print("\n" + "=" * 60)
