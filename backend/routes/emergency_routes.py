from fastapi import APIRouter, HTTPException, Depends, Query
from pydantic import BaseModel, Field
from database import supabase
from typing import List, Optional
from datetime import datetime, date, timedelta
from auth_middleware import get_current_user_role, verify_admin_or_staff

router = APIRouter()

# Define models for medicine inventory
class MedicineBase(BaseModel):
    name: str
    category: str
    quantity: int
    expiry_date: date

class MedicineCreate(MedicineBase):
    pass

class MedicineUpdate(BaseModel):
    name: Optional[str] = None
    category: Optional[str] = None
    quantity: Optional[int] = None
    expiry_date: Optional[date] = None

class MedicineQuantityUpdate(BaseModel):
    operation: str = Field(..., description="'set', 'add', or 'remove'")
    value: int = Field(..., description="Quantity value to set/add/remove")

class Medicine(MedicineBase):
    id: str
    created_at: datetime
    updated_at: Optional[datetime] = None
    updated_by: Optional[str] = None

# Get all medicines - All authenticated users can view
@router.get("/medicines", response_model=List[Medicine])
async def get_medicines(
    category: Optional[str] = Query(None, description="Filter by category"),
    search: Optional[str] = Query(None, description="Search by name"),
    user_data = Depends(get_current_user_role)
):
    try:
        query = supabase.table('medicine_inventory').select('*')
        
        # Apply filters if provided
        if category and category != "All Categories":
            query = query.eq('category', category)
            
        if search:
            query = query.ilike('name', f'%{search}%')
            
        # Order by name
        query = query.order('name')
        
        response = query.execute()
        
        if hasattr(response, 'error') and response.error:
            raise HTTPException(status_code=400, detail=str(response.error))
            
        return response.data
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to retrieve medicines: {str(e)}")

# Get categories
@router.get("/medicines/categories")
async def get_categories(user_data = Depends(get_current_user_role)):
    try:
        # Using RPC for this would be more efficient in a production environment
        # For now, fetch all distinct categories with a query
        response = supabase.table('medicine_inventory').select('category').execute()
        
        if hasattr(response, 'error') and response.error:
            raise HTTPException(status_code=400, detail=str(response.error))
            
        # Extract unique categories
        categories = set()
        for item in response.data:
            categories.add(item['category'])
            
        # Always include "All Categories" as the first option
        all_categories = ["All Categories"] + sorted(list(categories))
        
        return {"categories": all_categories}
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to retrieve categories: {str(e)}")

# Get low stock items count
@router.get("/medicines/low-stock-count")
async def get_low_stock_count(
    threshold: int = Query(10, description="Low stock threshold"),
    user_data = Depends(get_current_user_role)
):
    try:
        response = supabase.table('medicine_inventory').select('id').lt('quantity', threshold).execute()
        
        if hasattr(response, 'error') and response.error:
            raise HTTPException(status_code=400, detail=str(response.error))
            
        return {"count": len(response.data)}
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to retrieve low stock count: {str(e)}")

# Create a new medicine - Only Admin, Faculty, Staff
@router.post("/medicines", response_model=Medicine)
async def create_medicine(
    medicine: MedicineCreate, 
    user_data = Depends(verify_admin_or_staff)
):
    try:
        data = medicine.dict()
        
        # Add the user ID as the updater
        data["updated_by"] = user_data["user_id"]
            
        response = supabase.table('medicine_inventory').insert(data).execute()
        
        if hasattr(response, 'error') and response.error:
            raise HTTPException(status_code=400, detail=str(response.error))
            
        if not response.data or len(response.data) == 0:
            raise HTTPException(status_code=400, detail="Failed to create medicine")
            
        return response.data[0]
        
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to create medicine: {str(e)}")

# Update a medicine - Only Admin, Faculty, Staff
@router.put("/medicines/{medicine_id}", response_model=Medicine)
async def update_medicine(
    medicine_id: str, 
    medicine: MedicineUpdate, 
    user_data = Depends(verify_admin_or_staff)
):
    try:
        data = {k: v for k, v in medicine.dict().items() if v is not None}
        
        # Add metadata
        data["updated_at"] = datetime.now().isoformat()
        data["updated_by"] = user_data["user_id"]
            
        response = supabase.table('medicine_inventory').update(data).eq('id', medicine_id).execute()
        
        if hasattr(response, 'error') and response.error:
            raise HTTPException(status_code=400, detail=str(response.error))
            
        if not response.data or len(response.data) == 0:
            raise HTTPException(status_code=404, detail="Medicine not found")
            
        return response.data[0]
        
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to update medicine: {str(e)}")

# Update medicine quantity - Only Admin, Faculty, Staff
@router.patch("/medicines/{medicine_id}/quantity", response_model=Medicine)
async def update_quantity(
    medicine_id: str, 
    update: MedicineQuantityUpdate, 
    user_data = Depends(verify_admin_or_staff)
):
    try:
        # First get current quantity
        current = supabase.table('medicine_inventory').select('quantity').eq('id', medicine_id).execute()
        
        if hasattr(current, 'error') and current.error:
            raise HTTPException(status_code=400, detail=str(current.error))
            
        if not current.data or len(current.data) == 0:
            raise HTTPException(status_code=404, detail="Medicine not found")
            
        current_quantity = current.data[0]['quantity']
        new_quantity = 0
        
        # Calculate new quantity based on operation
        if update.operation == 'set':
            new_quantity = update.value
        elif update.operation == 'add':
            new_quantity = current_quantity + update.value
        elif update.operation == 'remove':
            new_quantity = max(0, current_quantity - update.value)  # Prevent negative quantities
        else:
            raise HTTPException(status_code=400, detail="Invalid operation. Use 'set', 'add', or 'remove'")
        
        # Update the quantity
        data = {
            "quantity": new_quantity,
            "updated_at": datetime.now().isoformat(),
            "updated_by": user_data["user_id"]
        }
            
        response = supabase.table('medicine_inventory').update(data).eq('id', medicine_id).execute()
        
        if hasattr(response, 'error') and response.error:
            raise HTTPException(status_code=400, detail=str(response.error))
            
        return response.data[0]
        
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to update quantity: {str(e)}")

# Delete a medicine - Only Admin, Faculty, Staff
@router.delete("/medicines/{medicine_id}")
async def delete_medicine(
    medicine_id: str,
    user_data = Depends(verify_admin_or_staff)
):
    try:
        response = supabase.table('medicine_inventory').delete().eq('id', medicine_id).execute()
        
        if hasattr(response, 'error') and response.error:
            raise HTTPException(status_code=400, detail=str(response.error))
            
        if not response.data or len(response.data) == 0:
            raise HTTPException(status_code=404, detail="Medicine not found or already deleted")
            
        return {"message": "Medicine deleted successfully"}
        
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to delete medicine: {str(e)}")

# Get medicine dashboard stats
@router.get("/medicines/stats")
async def get_medicine_stats(user_data = Depends(get_current_user_role)):
    try:
        # Get total count
        total_response = supabase.table('medicine_inventory').select('id', count='exact').execute()
        
        # Get low stock count
        low_stock_response = supabase.table('medicine_inventory').select('id', count='exact').lt('quantity', 10).execute()
        
        # Get expiring soon count (next 30 days)
        thirty_days_later = (datetime.now() + timedelta(days=30)).date().isoformat()
        today = datetime.now().date().isoformat()
        
        expiring_soon_response = supabase.table('medicine_inventory') \
            .select('id', count='exact') \
            .lte('expiry_date', thirty_days_later) \
            .gte('expiry_date', today) \
            .execute()
        
        # Get expired count
        expired_response = supabase.table('medicine_inventory') \
            .select('id', count='exact') \
            .lt('expiry_date', today) \
            .execute()
            
        return {
            "total_medicines": len(total_response.data),
            "low_stock": len(low_stock_response.data),
            "expiring_soon": len(expiring_soon_response.data),
            "expired": len(expired_response.data)
        }
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to retrieve medicine stats: {str(e)}")