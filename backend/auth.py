from fastapi import APIRouter, HTTPException

router = APIRouter()

fake_users = {
    "user1@example.com": {"password": "password123", "role": "student"},
    "admin@example.com": {"password": "adminpass", "role": "admin"},
}

@router.post("/login")
def login(data: dict):
    email = data["email"]
    password = data["password"]
    
    if email in fake_users and fake_users[email]["password"] == password:
        return {"role": fake_users[email]["role"]}
    
    raise HTTPException(status_code=401, detail="Invalid credentials")
