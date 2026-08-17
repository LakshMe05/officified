from fastapi import APIRouter, Depends, HTTPException, status, Request
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials
from supabase import create_client, Client
import os
import httpx
from pydantic import BaseModel
from typing import List, Optional, Dict, Any
from datetime import datetime

router = APIRouter()
security = HTTPBearer()

# Configuration
SUPABASE_URL = os.getenv("SUPABASE_URL")
SUPABASE_KEY = os.getenv("SUPABASE_KEY")
PORTANT_API_KEY = os.getenv("PORTANT_API_KEY")
PORTANT_API_URL = os.getenv("PORTANT_API_URL", "https://api.portant.co/v0/")
BACKEND_URL = os.getenv("BACKEND_URL")

supabase: Client = create_client(SUPABASE_URL, SUPABASE_KEY)

# Models (unchanged)
class TemplateCreate(BaseModel):
    name: str
    google_form_url: str
    allowed_roles: List[str]

class TemplateUpdate(BaseModel):
    name: Optional[str] = None
    google_form_url: Optional[str] = None
    allowed_roles: Optional[List[str]] = None

class DocumentGenerateRequest(BaseModel):
    template_id: str
    form_data: Dict[str, Any]
    signers: List[Dict[str, Any]]
    callback_url: Optional[str] = None

# Auth (unchanged)
async def get_current_user(credentials: HTTPAuthorizationCredentials = Depends(security)):
    try:
        user = supabase.auth.api.get_user(credentials.credentials)
        return user
    except Exception as e:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid authentication credentials",
            headers={"Authorization": PORTANT_API_KEY},
        )

def check_user_role(user: Dict, required_role: str) -> bool:
    user_roles = user.get("user_metadata", {}).get("roles", [])
    return required_role.lower() in [r.lower() for r in user_roles]

# Updated Templates Endpoints
@router.get("/templates")
async def get_templates(user: Dict = Depends(get_current_user)):
    try:
        user_role = user.get("user_metadata", {}).get("role", "").lower()
        
        query = supabase.table("document_templates").select("*").order("created_at", ascending=False)
        
        if user_role != "Staff":
            query = query.contains("allowed_roles", [user_role])
        
        response = query.execute()
        return response.data or []
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

# Rest of the endpoints remain unchanged
@router.post("/templates")
async def create_template(template: TemplateCreate, user: Dict = Depends(get_current_user)):
    if not check_user_role(user, "Staff"):
        raise HTTPException(status_code=403, detail="Only staff can create templates")
    try:
        new_template = {
            "name": template.name,
            "google_form_url": template.google_form_url,
            "allowed_roles": template.allowed_roles,
            "created_at": datetime.utcnow().isoformat()
        }
        response = supabase.table("document_templates").insert(new_template).execute()
        return response.data[0]
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

# ... (keep all other existing endpoints exactly as they were)

@router.post("/webhooks/portant")
async def portant_webhook(request: Request):
    data = await request.json()
    print(f"Received Portant webhook: {data}")
    return {"status": "received"}