from fastapi import APIRouter, Depends, HTTPException, status
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials
from pydantic import BaseModel
from typing import Optional
import logging
from supabase import create_client
import os
from dotenv import load_dotenv

# Load environment variables first
load_dotenv()

# Initialize Supabase client
supabase = create_client(
    os.getenv("SUPABASE_URL"),
    os.getenv("SUPABASE_KEY")
)

# Configure logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

router = APIRouter()
security = HTTPBearer()

# --------------------------
# Authentication Middleware
# --------------------------
async def get_current_user(credentials: HTTPAuthorizationCredentials = Depends(security)):
    """Authentication middleware with enhanced security"""
    token = credentials.credentials
    try:
        # Verify token with Supabase
        user = supabase.auth.get_user(token)
        if not user or not user.user:
            logger.warning(f"Invalid token attempt: {token[:6]}...")
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="Invalid authentication credentials",
                headers={"WWW-Authenticate": "Bearer"},
            )

        # Fetch user profile
        profile = supabase.table('profiles') \
            .select('*') \
            .eq('user_id', user.user.id) \
            .single() \
            .execute()

        if not profile.data:
            logger.error(f"Profile missing for user: {user.user.id}")
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="User profile not found"
            )

        return {
            "id": user.user.id,
            "email": user.user.email,
            "role": profile.data.get('role', 'student'),
            **profile.data
        }

    except HTTPException as he:
        raise he
    except Exception as e:
        logger.error(f"Authentication error: {str(e)}")
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Could not validate credentials",
            headers={"WWW-Authenticate": "Bearer"},
        )

# --------------------------
# Profile Models
# --------------------------
class ProfileUpdate(BaseModel):
    display_name: Optional[str] = None
    avatar_url: Optional[str] = None
    department: Optional[str] = None

# --------------------------
# Profile Endpoints
# --------------------------
@router.get("/profile", summary="Get user profile")
async def get_profile(user: dict = Depends(get_current_user)):
    """Get complete user profile with role-specific data"""
    try:
        # Use singular table names as per your schema
        role_table = user['role'].lower()  # 'student' instead of 'student'
        
        try:
            role_data = supabase.table(role_table) \
                .select('*') \
                .eq('user_id', user['id']) \
                .single() \
                .execute()
                
            role_info = role_data.data
        except Exception as role_error:
            logger.warning(f"Role table {role_table} access failed for user {user['id']}: {str(role_error)}")
            role_info = None

        return {
            "profile": user,
            "role_data": role_info
        }

    except Exception as e:
        logger.error(f"Profile fetch error for {user['id']}: {str(e)}")
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="Failed to retrieve profile data"
        )

@router.put("/profile", summary="Update user profile")
async def update_profile(
    update: ProfileUpdate,
    user: dict = Depends(get_current_user)
):
    """Update user profile information"""
    try:
        # Filter None values to prevent overwriting with null
        update_data = {k: v for k, v in update.dict().items() if v is not None}
        
        # Update profile
        supabase.table('profiles') \
            .update(update_data) \
            .eq('user_id', user['id']) \
            .execute()

        return {"message": "Profile updated successfully"}

    except Exception as e:
        logger.error(f"Profile update error for {user['id']}: {str(e)}")
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="Failed to update profile"
        )