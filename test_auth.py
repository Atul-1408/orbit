"""
Test script for Authentication System
Run this after starting the server with: python -m uvicorn backend.main:app --reload
"""

import requests

BASE_URL = "http://127.0.0.1:8000"

def test_auth_flow():
    print("=" * 60)
    print("Testing Authentication System")
    print("=" * 60)
    
    # Test 1: Register a new user
    print("\n1. Registering new user...")
    register_data = {
        "username": "authuser",
        "password": "SecurePass123!"
    }
    
    response = requests.post(f"{BASE_URL}/auth/register", json=register_data)
    print(f"   Status: {response.status_code}")
    print(f"   Response: {response.json()}")
    
    if response.status_code == 201:
        print("   ✅ User registered successfully!")
    elif response.status_code == 400:
        print("   ⚠️  User already exists (that's okay)")
    else:
        print(f"   ❌ Registration failed: {response.text}")
        return
    
    # Test 2: Login
    print("\n2. Logging in...")
    login_data = {
        "username": "authuser",
        "password": "SecurePass123!"
    }
    
    response = requests.post(f"{BASE_URL}/auth/login", data=login_data)
    print(f"   Status: {response.status_code}")
    
    if response.status_code == 200:
        tokens = response.json()
        access_token = tokens["access_token"]
        refresh_token = tokens.get("refresh_token")
        print(f"   ✅ Login successful!")
        print(f"   Access Token: {access_token[:50]}...")
        if refresh_token:
            print(f"   Refresh Token: {refresh_token[:50]}...")
    else:
        print(f"   ❌ Login failed: {response.text}")
        return
    
    # Test 3: Get current user info
    print("\n3. Getting current user info...")
    headers = {"Authorization": f"Bearer {access_token}"}
    response = requests.get(f"{BASE_URL}/auth/me", headers=headers)
    print(f"   Status: {response.status_code}")
    
    if response.status_code == 200:
        user_data = response.json()
        print(f"   ✅ User info retrieved!")
        print(f"   Username: {user_data['username']}")
        print(f"   Growth Score: {user_data['growth_score']}")
    else:
        print(f"   ❌ Failed to get user info: {response.text}")
        return
    
    # Test 4: Try accessing protected finance endpoint
    print("\n4. Testing protected finance endpoint...")
    response = requests.get(f"{BASE_URL}/finance/", headers=headers)
    print(f"   Status: {response.status_code}")
    
    if response.status_code == 200:
        print(f"   ✅ Access to finance endpoint successful!")
        print(f"   Transactions: {len(response.json())} found")
    else:
        print(f"   ❌ Finance endpoint access failed: {response.text}")
    
    # Test 5: Try accessing without token (should fail)
    print("\n5. Testing protected endpoint WITHOUT token...")
    response = requests.get(f"{BASE_URL}/finance/")
    print(f"   Status: {response.status_code}")
    
    if response.status_code == 401:
        print(f"   ✅ Correctly rejected unauthorized request!")
    else:
        print(f"   ❌ Should have returned 401 Unauthorized")
    
    # Test 6: Create a transaction
    print("\n6. Creating a transaction...")
    transaction_data = {
        "title": "Test Income",
        "amount": 1000.0,
        "type": "income",
        "category": "salary"
    }
    
    response = requests.post(f"{BASE_URL}/finance/", json=transaction_data, headers=headers)
    print(f"   Status: {response.status_code}")
    
    if response.status_code == 200:
        print(f"   ✅ Transaction created successfully!")
        print(f"   Transaction: {response.json()}")
    else:
        print(f"   ❌ Transaction creation failed: {response.text}")
    
    # Test 7: Refresh token
    if refresh_token:
        print("\n7. Testing token refresh...")
        response = requests.post(
            f"{BASE_URL}/auth/refresh",
            params={"refresh_token": refresh_token}
        )
        print(f"   Status: {response.status_code}")
        
        if response.status_code == 200:
            new_tokens = response.json()
            print(f"   ✅ Token refreshed successfully!")
            print(f"   New Access Token: {new_tokens['access_token'][:50]}...")
        else:
            print(f"   ❌ Token refresh failed: {response.text}")
    
    print("\n" + "=" * 60)
    print("✅ All authentication tests completed!")
    print("=" * 60)

if __name__ == "__main__":
    try:
        test_auth_flow()
    except requests.exceptions.ConnectionError:
        print("❌ Error: Could not connect to server at http://127.0.0.1:8000")
        print("   Make sure the server is running with: python -m uvicorn backend.main:app --reload")
    except Exception as e:
        print(f"❌ Unexpected error: {e}")
