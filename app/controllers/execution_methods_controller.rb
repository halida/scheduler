class ExecutionMethodsController < SimpleController
  def index
    if params[:keyword].present?
      @items = @items.where("title like ?", "%#{params[:keyword]}%")
    end
    super
  end

  def show
    @items = Scheduler::Searcher.plans(@item.plans, params)
  end

  private

  def resource_params
    params.require(:item).permit(:title, :execution_type, :parameters_text, :enabled)
  end
end
