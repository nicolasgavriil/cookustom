"""Allow tablespoons and teaspoons as ingredient units.

Revision ID: b6d24c8fa301
Revises: a7b8c9d0e1f2
"""

from collections.abc import Sequence

from alembic import op

revision: str = "b6d24c8fa301"
down_revision: str | None = "a7b8c9d0e1f2"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.drop_constraint("ck_ingredients_unit", "ingredients", type_="check")
    op.create_check_constraint(
        "ck_ingredients_unit",
        "ingredients",
        "unit in ('g', 'ml', 'piece', 'tbsp', 'tsp')",
    )


def downgrade() -> None:
    # PostgreSQL rejects the old constraint if any spoon measurements remain.
    op.drop_constraint("ck_ingredients_unit", "ingredients", type_="check")
    op.create_check_constraint(
        "ck_ingredients_unit", "ingredients", "unit in ('g', 'ml', 'piece')"
    )
