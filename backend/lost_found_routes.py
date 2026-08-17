# lost_found_routes.py
from fastapi import APIRouter, HTTPException, Depends, Body, UploadFile, File, Form
from pydantic import BaseModel, Field
from typing import Optional, List
from uuid import UUID
from datetime import datetime
from database import supabase
import logging
from auth_middleware import get_current_user
import os
from pathlib import Path

# Configure logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

router = APIRouter(prefix="/lost-found", tags=["lost-found"])

# ---------- Pydantic Models ----------
class ItemBase(BaseModel):
    title: str
    status: str
    category: Optional[str] = None
    description: Optional[str] = None
    location: Optional[str] = None
    contact_info: Optional[str] = None
    image_url: Optional[str] = None

class ItemCreate(ItemBase):
    pass

class ItemUpdate(BaseModel):
    title: Optional[str] = None
    status: Optional[str] = None
    category: Optional[str] = None
    description: Optional[str] = None
    location: Optional[str] = None
    contact_info: Optional[str] = None
    image_url: Optional[str] = None

class ItemResponse(ItemBase):
    id: UUID
    date: datetime
    reported_by: UUID

# ---------- API Routes ----------
@router.get("/items", response_model=List[ItemResponse])
async def get_all_items(current_user: dict = Depends(get_current_user)):
    """Get all lost and found items"""
    try:
        logger.info(f"Fetching all lost and found items")
        response = supabase.table('lost_found_items').select('*').order('date', desc=True).execute()
        
        if hasattr(response, 'error') and response.error:
            logger.error(f"Error fetching items: {response.error}")
            raise HTTPException(status_code=500, detail="Failed to fetch items")
        
        return response.data
    except Exception as e:
        logger.error(f"Unexpected error fetching items: {str(e)}")
        raise HTTPException(status_code=500, detail=f"Internal server error: {str(e)}")

@router.get("/items/lost", response_model=List[ItemResponse])
async def get_lost_items(current_user: dict = Depends(get_current_user)):
    """Get only lost items"""
    try:
        logger.info(f"Fetching lost items")
        response = supabase.table('lost_found_items').select('*').eq('status', 'Lost').order('date', desc=True).execute()
        
        if hasattr(response, 'error') and response.error:
            logger.error(f"Error fetching lost items: {response.error}")
            raise HTTPException(status_code=500, detail="Failed to fetch lost items")
        
        return response.data
    except Exception as e:
        logger.error(f"Unexpected error fetching lost items: {str(e)}")
        raise HTTPException(status_code=500, detail=f"Internal server error: {str(e)}")

@router.get("/items/found", response_model=List[ItemResponse])
async def get_found_items(current_user: dict = Depends(get_current_user)):
    """Get only found items"""
    try:
        logger.info(f"Fetching found items")
        response = supabase.table('lost_found_items').select('*').eq('status', 'Found').order('date', desc=True).execute()
        
        if hasattr(response, 'error') and response.error:
            logger.error(f"Error fetching found items: {response.error}")
            raise HTTPException(status_code=500, detail="Failed to fetch found items")
        
        return response.data
    except Exception as e:
        logger.error(f"Unexpected error fetching found items: {str(e)}")
        raise HTTPException(status_code=500, detail=f"Internal server error: {str(e)}")

@router.get("/items/{item_id}", response_model=ItemResponse)
async def get_item_by_id(item_id: UUID, current_user: dict = Depends(get_current_user)):
    """Get a specific item by ID"""
    try:
        logger.info(f"Fetching item with ID: {item_id}")
        response = supabase.table('lost_found_items').select('*').eq('id', str(item_id)).execute()
        
        if hasattr(response, 'error') and response.error:
            logger.error(f"Error fetching item: {response.error}")
            raise HTTPException(status_code=500, detail="Failed to fetch item")
        
        if not response.data:
            raise HTTPException(status_code=404, detail="Item not found")
        
        return response.data[0]
    except HTTPException:
        raise
    except Exception as e:
        logger.error(f"Unexpected error fetching item: {str(e)}")
        raise HTTPException(status_code=500, detail=f"Internal server error: {str(e)}")

@router.post("/items", response_model=ItemResponse)
async def create_item(item: ItemCreate, current_user: dict = Depends(get_current_user)):
    """Create a new lost or found item"""
    try:
        logger.info(f"Creating new {item.status} item: {item.title}")
        
        # Validate the status
        if item.status not in ['Lost', 'Found']:
            raise HTTPException(status_code=400, detail="Status must be either 'Lost' or 'Found'")
        
        # Add user ID to the item data
        item_data = item.dict()
        item_data["reported_by"] = current_user["id"]
        
        # Insert into database
        response = supabase.table('lost_found_items').insert(item_data).execute()
        
        if hasattr(response, 'error') and response.error:
            logger.error(f"Error creating item: {response.error}")
            raise HTTPException(status_code=500, detail="Failed to create item")
        
        return response.data[0]
    except HTTPException:
        raise
    except Exception as e:
        logger.error(f"Unexpected error creating item: {str(e)}")
        raise HTTPException(status_code=500, detail=f"Internal server error: {str(e)}")

@router.put("/items/{item_id}", response_model=ItemResponse)
async def update_item(item_id: UUID, item: ItemUpdate, current_user: dict = Depends(get_current_user)):
    """Update an existing item"""
    try:
        logger.info(f"Updating item with ID: {item_id}")
        
        # Check if item exists and belongs to the user
        check_response = supabase.table('lost_found_items').select('reported_by').eq('id', str(item_id)).execute()
        
        if not check_response.data:
            raise HTTPException(status_code=404, detail="Item not found")
            
        # Verify ownership or admin status
        reported_by = check_response.data[0]['reported_by']
        if reported_by != current_user["id"] and current_user.get("role") not in ["Staff", "Teacher"]:
            raise HTTPException(status_code=403, detail="You don't have permission to update this item")
        
        # Validate status if being updated
        if item.status is not None and item.status not in ['Lost', 'Found']:
            raise HTTPException(status_code=400, detail="Status must be either 'Lost' or 'Found'")
        
        # Update the item
        item_data = {k: v for k, v in item.dict().items() if v is not None}
        response = supabase.table('lost_found_items').update(item_data).eq('id', str(item_id)).execute()
        
        if hasattr(response, 'error') and response.error:
            logger.error(f"Error updating item: {response.error}")
            raise HTTPException(status_code=500, detail="Failed to update item")
        
        if not response.data:
            raise HTTPException(status_code=404, detail="Item not found")
            
        return response.data[0]
    except HTTPException:
        raise
    except Exception as e:
        logger.error(f"Unexpected error updating item: {str(e)}")
        raise HTTPException(status_code=500, detail=f"Internal server error: {str(e)}")

@router.delete("/items/{item_id}")
async def delete_item(item_id: UUID, current_user: dict = Depends(get_current_user)):
    """Delete an item"""
    try:
        logger.info(f"Deleting item with ID: {item_id}")
        
        # Check if item exists and belongs to the user
        check_response = supabase.table('lost_found_items').select('reported_by').eq('id', str(item_id)).execute()
        
        if not check_response.data:
            raise HTTPException(status_code=404, detail="Item not found")
            
        # Verify ownership or admin status
        reported_by = check_response.data[0]['reported_by']
        if reported_by != current_user["id"] and current_user.get("role") not in ["Staff", "Teacher"]:
            raise HTTPException(status_code=403, detail="You don't have permission to delete this item")
        
        # Delete the item
        response = supabase.table('lost_found_items').delete().eq('id', str(item_id)).execute()
        
        if hasattr(response, 'error') and response.error:
            logger.error(f"Error deleting item: {response.error}")
            raise HTTPException(status_code=500, detail="Failed to delete item")
            
        return {"message": "Item deleted successfully"}
    except HTTPException:
        raise
    except Exception as e:
        logger.error(f"Unexpected error deleting item: {str(e)}")
        raise HTTPException(status_code=500, detail=f"Internal server error: {str(e)}")

@router.post("/items/{item_id}/image")
async def upload_item_image(
    item_id: UUID, 
    file: UploadFile = File(...),
    current_user: dict = Depends(get_current_user)
):
    """Upload an image for an item"""
    try:
        logger.info(f"Uploading image for item with ID: {item_id}")
        
        # Check if item exists and belongs to the user
        check_response = supabase.table('lost_found_items').select('reported_by').eq('id', str(item_id)).execute()
        
        if not check_response.data:
            raise HTTPException(status_code=404, detail="Item not found")
            
        # Verify ownership or admin status
        reported_by = check_response.data[0]['reported_by']
        if reported_by != current_user["id"] and current_user.get("role") not in ["Staff", "Teacher"]:
            raise HTTPException(status_code=403, detail="You don't have permission to update this item")
        
        # Check file type
        allowed_extensions = ['.jpg', '.jpeg', '.png']
        file_ext = os.path.splitext(file.filename)[1].lower()
        if file_ext not in allowed_extensions:
            raise HTTPException(status_code=400, detail="Only JPG, JPEG, and PNG files are allowed")
        
        # Upload file to Supabase Storage
        file_path = f"lost_found/{item_id}{file_ext}"
        file_content = await file.read()
        
        # Upload to Supabase Storage
        storage_response = supabase.storage.from_("items").upload(
            file_path,
            file_content,
            file_options={"content-type": file.content_type}
        )
        
        if hasattr(storage_response, 'error') and storage_response.error:
            logger.error(f"Error uploading file: {storage_response.error}")
            raise HTTPException(status_code=500, detail="Failed to upload file")
        
        # Get the public URL
        public_url = supabase.storage.from_("items").get_public_url(file_path)
        
        # Update the item with the image URL
        update_response = supabase.table('lost_found_items').update(
            {"image_url": public_url}
        ).eq('id', str(item_id)).execute()
        
        if hasattr(update_response, 'error') and update_response.error:
            logger.error(f"Error updating item with image URL: {update_response.error}")
            raise HTTPException(status_code=500, detail="Failed to update item with image URL")
        
        return {"message": "Image uploaded successfully", "image_url": public_url}
    except HTTPException:
        raise
    except Exception as e:
        logger.error(f"Unexpected error uploading image: {str(e)}")
        raise HTTPException(status_code=500, detail=f"Internal server error: {str(e)}")