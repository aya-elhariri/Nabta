from datetime import datetime
import secrets, re
from fastapi import APIRouter, Depends
from pydantic import BaseModel, Field, ConfigDict
from .access import actor, hasher
from .policy import descriptions, worker, decode, CL
from .db import connect, require

router = APIRouter()


class Assignment(BaseModel):
    model_config = ConfigDict(extra="forbid")
    user_id: int | None = None
    email: str = Field(max_length=120)
    username: str = Field(min_length=1, max_length=50)
    role: str
    employee_id: int | None = None
    warehouse_id: int | None = None
    customer_id: int | None = None
    password: str | None = Field(default=None, min_length=12, max_length=128)
    active: bool = True


@router.get("/team")
def team(u=Depends(actor)):
    require(u.admin, "System administration only.", 403)
    with connect() as db:
        people = db.rows(
            """select user_id,username,email,employee_id,account_status,last_login_at from system_users order by username"""
        )
        grants = db.rows(
            """select ur.user_id,ur.warehouse_id,r.role_name from user_roles ur join roles r on ur.role_id=r.role_id where r.is_active='Y' and (ur.expires_at is null or ur.expires_at>CURRENT_TIMESTAMP)"""
        )
        for person in people:
            matches = [g for g in grants if g["user_id"] == person["user_id"]]
            g = matches[0] if len(matches) == 1 else {}
            role, company = decode(g.get("role_name"))
            person.update(
                role=role if role in descriptions else None,
                customer_id=company,
                warehouse_id=g.get("warehouse_id"),
            )
        return dict(
            me=u.id,
            people=people,
            roles=descriptions,
            employees=db.rows(
                "select employee_id,first_name,last_name from employees where employment_status='ACTIVE' order by first_name"
            ),
            sites=db.rows(
                "select warehouse_id,warehouse_name from warehouses where warehouse_status='ACTIVE'"
            ),
            companies=db.rows(
                "select customer_id,customer_name from customers where customer_status='ACTIVE'"
            ),
        )


@router.post("/team")
def assign(a: Assignment, u=Depends(actor)):
    require(u.admin, "System administration only.", 403)
    require(a.user_id != u.id, "Another administrator must change your account.", 403)
    require(a.role in descriptions, "Choose a supported role.", 422)
    email = a.email.lower().strip()
    require(
        re.fullmatch(r"[^@\s]+@[^@\s]+\.[^@\s]+", email) and a.username.strip(),
        "Check email and username.",
        422,
    )
    with connect(True) as db:
        before = db.one("system_users", True, user_id=a.user_id) if a.user_id else {}
        if before:
            require(
                before["email"].lower() == email,
                "Account email cannot be changed here.",
            )
        require(
            not any(
                r["user_id"] != a.user_id
                for r in db.rows(
                    "select user_id from system_users where lower(email)=:mail",
                    {"mail": email},
                )
            ),
            "Email already assigned.",
        )
        emp = None
        warehouse = None
        role = a.role
        if role in worker:
            warehouse = a.warehouse_id
            if warehouse is not None:
                db.one("warehouses", warehouse_id=warehouse, warehouse_status="ACTIVE")
            emp = a.employee_id
            if emp:
                db.one("employees", employee_id=emp, employment_status="ACTIVE")
            else:
                first, _, last = a.username.strip().partition(" ")
                emp = db.insert(
                    "employees",
                    dict(
                        first_name=first,
                        last_name=last or first,
                        employee_number="APP-" + secrets.token_hex(6),
                        email=email,
                        job_title=role.replace("_", " ").title(),
                        hire_date=datetime.now(),
                    ),
                )
        if role == CL:
            require(a.customer_id, "Choose a client company.", 422)
            db.one("customers", customer_id=a.customer_id, customer_status="ACTIVE")
            role += f"_{a.customer_id}"
        roles = db.find("roles", role_name=role)
        if roles:
            require(roles[0]["is_active"] == "Y", "This role is inactive.")
            rid = roles[0]["role_id"]
        else:
            rid = db.insert(
                "roles", dict(role_name=role, role_description=descriptions[a.role])
            )
        values = dict(
            username=a.username.strip(),
            email=email,
            employee_id=emp,
            account_status="ACTIVE" if a.active else "SUSPENDED",
        )
        if a.password:
            values["password_hash"] = hasher.hash(a.password)
        if before:
            uid = a.user_id
            db.update("system_users", values, user_id=uid)
            db.run("delete from user_roles where user_id=:target_id", {"target_id": uid})
        else:
            require(a.password, "Set an initial password.", 422)
            uid = db.insert("system_users", values)
        db.insert("user_roles", dict(user_id=uid, warehouse_id=warehouse, role_id=rid))
        db.audit(
            u.id,
            "system_users",
            uid,
            "UPDATE" if before else "INSERT",
            before,
            dict(**values, role=role, warehouse_id=warehouse),
        )
        return {"user_id": uid}


@router.get("/portal")
def portal(u=Depends(actor)):
    require(u.role == CL and u.company, "Client account required.", 403)
    with connect() as db:
        params = {"company": u.company}
        orders = db.rows(
            """select o.order_number,o.order_date,o.order_status,o.total_amount,o.payment_status,s.shipment_number,s.tracking_number,s.shipment_status,p.delivered_at from sales_orders o left join shipments s on s.sales_order_id=o.sales_order_id left join proof_of_delivery p on p.shipment_id=s.shipment_id where o.customer_id=:company order by o.order_date desc""",
            params,
        )
        events = db.rows(
            """select s.shipment_number,e.event_type,e.event_timestamp,e.event_location from tracking_events e join shipments s on s.shipment_id=e.shipment_id join sales_orders o on o.sales_order_id=s.sales_order_id where o.customer_id=:company order by e.event_timestamp desc""",
            params,
        )
        items = db.rows(
            """select o.order_number,p.product_name,l.ordered_quantity from sales_order_lines l join sales_orders o on o.sales_order_id=l.sales_order_id join products p on p.product_id=l.product_id where o.customer_id=:company""",
            params,
        )
        return dict(
            name=db.one("customers", customer_id=u.company)["customer_name"],
            orders=orders,
            events=events,
            items=items,
        )
