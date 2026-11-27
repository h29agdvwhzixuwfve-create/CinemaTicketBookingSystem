import streamlit as st


def metric_card(label: str, value, helper: str, icon: str) -> None:
    st.markdown(
        f"<div class='metric-card'><div class='metric-icon'>{icon}</div>"
        f"<div class='metric-label'>{label}</div><div class='metric-value'>{value}</div>"
        f"<div class='metric-helper'>{helper}</div></div>",
        unsafe_allow_html=True,
    )

