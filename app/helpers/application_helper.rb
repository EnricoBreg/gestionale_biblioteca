module ApplicationHelper
  def due_label(loan)
    days = (loan.due_on - Date.current).to_i

    if days.negative? then  pluralize(-days, "giorno di ritardo", plural: "giorni di ritardo")
    elsif days.zero? then   "Scade oggi"
    else                    "Tra #{pluralize(days, "giorno", plural: "giorni")}"
    end
  end
end
